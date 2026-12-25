//! Client for the GentleGiants wod website.

use std::{collections::HashMap, net::SocketAddr};

use chrono::NaiveDate;
use reqwest::{
    Client, Proxy, StatusCode,
    header::{LOCATION, ORIGIN},
    redirect::Policy,
};
use serde::Deserialize;
use tokio::net::lookup_host;

use crate::{Error, Result};

const HOST: &str = "gentle-giants.at";
const URL: &str = "https://gentle-giants.at";
/// The SOCKS proxy of the local Tor daemon. With `socks5` instead of `socks5h` the host is resolved
/// locally.
const TOR_PROXY: &str = "socks5://127.0.0.1:9050";
const USER_AGENT: &str = "Mozilla/5.0 (X11; Linux x86_64; rv:130.0) Gecko/20100101 Firefox/130.0";

#[derive(Deserialize, Debug)]
struct WodResponse {
    /// `None` if no wods are published for the current week.
    week: Option<WodWeek>,
}

#[derive(Deserialize, Debug)]
struct WodWeek {
    days: Vec<WodDay>,
}

#[derive(Deserialize, Debug)]
struct WodDay {
    date: NaiveDate,
    sections: Vec<WodSection>,
}

#[derive(Deserialize, Debug)]
struct WodSection {
    label: String,
    title: String,
    lines: Vec<WodLine>,
    /// Empty for the regular group class, otherwise the name of the special class.
    #[serde(rename = "c")]
    class: String,
}

#[derive(Deserialize, Debug)]
struct WodLine {
    #[serde(rename = "t")]
    text: String,
    #[serde(rename = "k")]
    kind: String,
}

/// Fetches the wods of all classes for `date` and returns them as map from class name to wod
/// description.
///
/// The class name is empty for the regular group class, otherwise the name of the special class.
pub async fn fetch_wod(
    username: &str,
    password: &str,
    date: NaiveDate,
) -> Result<HashMap<String, String>> {
    // The website is not reachable over IPv4 from most Tor exits.
    let ipv6_addrs: Vec<_> = lookup_host((HOST, 443))
        .await?
        .filter(SocketAddr::is_ipv6)
        .collect();

    let client = Client::builder()
        .cookie_store(true)
        .redirect(Policy::none())
        .user_agent(USER_AGENT)
        .proxy(Proxy::all(TOR_PROXY)?)
        .resolve_to_addrs(HOST, &ipv6_addrs)
        .build()?;

    let response = client
        .post(format!("{URL}/wod/login.php"))
        .header(ORIGIN, URL)
        .form(&[("user", username), ("password", password)])
        .send()
        .await?;
    let location = response
        .headers()
        .get(LOCATION)
        .and_then(|location| location.to_str().ok());
    if response.status() != StatusCode::SEE_OTHER || location != Some("/wod/") {
        return Err(Error::UnexpectedResponse(format!(
            "wod login responded with status {} and location {location:?}",
            response.status()
        )));
    }

    let wod: WodResponse = client
        .get(format!("{URL}/wod/data.php"))
        .send()
        .await?
        .error_for_status()?
        .json()
        .await?;

    Ok(wod
        .week
        .and_then(|week| week.days.into_iter().find(|day| day.date == date))
        .map_or_default(|day| format_wods(&day.sections)))
}

/// Formats the wod of each class from its sections and returns them as map from class name to
/// wod description.
fn format_wods(sections: &[WodSection]) -> HashMap<String, String> {
    let mut wods: HashMap<String, Vec<String>> = HashMap::new();
    for section in sections {
        let header = match (section.label.as_str(), section.title.as_str()) {
            ("", title) => title.to_owned(),
            (label, "") => label.to_owned(),
            (label, title) => format!("{label}: {title}"),
        };
        let lines = section.lines.iter().map(|line| {
            if line.kind == "item" {
                format!("- {}", line.text)
            } else {
                line.text.clone()
            }
        });
        let section_description = (!header.is_empty())
            .then_some(header)
            .into_iter()
            .chain(lines)
            .collect::<Vec<_>>()
            .join("\n");
        wods.entry(section.class.clone())
            .or_default()
            .push(section_description);
    }

    wods.into_iter()
        .map(|(class, sections)| (class, sections.join("\n\n")))
        .collect()
}

#[cfg(test)]
mod tests {
    use rstest::rstest;

    use super::*;

    #[test]
    fn wod_response_accepts_null_week() {
        let wod: WodResponse = serde_json::from_str(r#"{"week":null}"#).unwrap();

        assert!(wod.week.is_none());
    }

    #[rstest]
    #[case::group_and_special_class(
        r#"[
            {"label":"A","title":"Warm up","lines":[{"t":"2 Sets:","k":"text"},{"t":"10 Snatch","k":"item"},{"t":"+","k":"text"},{"t":"Rest 60 sec","k":"note"}],"g":"warmup","c":""},
            {"label":"","title":"Gymnastics class","lines":[{"t":"Warm-up","k":"text"}],"g":"gymnastics","c":"Gymnastics"},
            {"label":"","title":"Partner","lines":[{"t":"1. 3-5 HSPU","k":"num"}],"g":"team","c":""}
        ]"#,
        &[
            ("", "A: Warm up\n2 Sets:\n- 10 Snatch\n+\nRest 60 sec\n\nPartner\n1. 3-5 HSPU"),
            ("Gymnastics", "Gymnastics class\nWarm-up"),
        ]
    )]
    #[case::label_without_title(
        r#"[{"label":"B","title":"","lines":[{"t":"Backsquat","k":"text"}],"c":""}]"#,
        &[("", "B\nBacksquat")]
    )]
    #[case::without_header(
        r#"[{"label":"","title":"","lines":[{"t":"Backsquat","k":"text"}],"c":""}]"#,
        &[("", "Backsquat")]
    )]
    #[case::no_sections("[]", &[])]
    fn format_wods_formats_sections_by_class(
        #[case] sections: &str,
        #[case] wods: &[(&str, &str)],
    ) {
        let sections: Vec<WodSection> = serde_json::from_str(sections).unwrap();
        let wods: HashMap<_, _> = wods
            .iter()
            .map(|(class, wod)| ((*class).to_owned(), (*wod).to_owned()))
            .collect();

        assert_eq!(wods, format_wods(&sections));
    }
}
