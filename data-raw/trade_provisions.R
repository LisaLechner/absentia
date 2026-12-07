# Builds data/trade_provisions.rda and data/trade_provision_shares.rda:
# nine core provisions of trade agreements (DESTA) and their real shares, as used in Lechner (2026).
devtools::load_all()

trade_provisions <- categories(
  name = c("dispute_settlement", "safeguards", "anti_dumping", "subsidies", "sps", "tbt",
           "ipr_substantive", "procurement_substantive", "services_substantive", "space_mining"),
  definition = c(
    paste("provisions for settling disputes between the parties (consultations, referral to a joint committee,",
          "mediation, arbitration panels or a court); no separate article is needed"),
    "safeguard provisions: measures to protect a domestic industry against a surge of imports from the other party",
    "provisions on anti-dumping measures (measures against dumped imports)",
    "provisions on subsidies or state aid, including agricultural or export subsidies",
    "a chapter or provisions on sanitary and phytosanitary measures (food safety, animal and plant health)",
    "a chapter or provisions on technical barriers to trade (technical regulations, standards, conformity assessment)",
    "substantive provisions protecting intellectual property rights; a general aim (e.g. in the preamble) does not count",
    paste("substantive provisions on public procurement (concrete obligations); a general aim, a list of areas of",
          "cooperation or a plan to negotiate later does not count"),
    paste("substantive provisions liberalising trade in services (e.g. national treatment, market access, schedules",
          "of commitments); a general aim does not count"),
    "rules on the exploration and mining of the Moon and other celestial bodies"),
  heading = c("disput|arbitrat", "safeguard", "dumping", "subsid|state aid", "sanitary",
              "technical barriers|technical regulation|standards", "intellectual property",
              "procurement", "services", NA),
  placebo = c(rep(FALSE, 9), TRUE))

# Shares among the 507 DESTA base treaties with an English, readable text.
# Two-level provisions: only the substantive level counts as present.
trade_provision_shares <- tibble::tibble(
  category = trade_provisions$name[1:9],
  share = c(92.3, 86.0, 78.3, 74.3, 67.9, 61.7, 30.8, 19.5, 31.8),
  n = 507L)

usethis::use_data(trade_provisions, trade_provision_shares, overwrite = TRUE)
