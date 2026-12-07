# Builds data/desta_core.rda, data/desta_core_shares.rda and data/toy_agreements.rda
devtools::load_all()

desta_core <- provisions(
  name = c("dispute_settlement", "safeguards", "anti_dumping", "subsidies", "sps", "tbt",
           "ipr_substantive", "procurement_substantive", "services_substantive", "space_mining"),
  label = c(
    "provisions for settling disputes between the parties (consultations, referral to a joint committee, mediation, arbitration panels or a court); no separate article is needed",
    "safeguard provisions for the parties: measures to protect a domestic industry against a surge of imports from the other party",
    "provisions on anti-dumping measures (measures against dumped imports)",
    "provisions on subsidies or state aid, including agricultural or export subsidies",
    "a chapter or provisions on sanitary and phytosanitary measures (food safety, animal and plant health)",
    "a chapter or provisions on technical barriers to trade (technical regulations, standards, conformity assessment)",
    "substantive provisions protecting intellectual property rights; a general aim (e.g. in the preamble) does not count",
    "substantive provisions on public procurement (concrete obligations); a general aim, a list of areas of cooperation or a plan to negotiate later does not count",
    "substantive provisions liberalising trade in services (e.g. national treatment, market access, schedules of commitments); a general aim does not count",
    "rules on the exploration and mining of the Moon and other celestial bodies"),
  pattern = c("disput|arbitrat", "safeguard", "dumping", "subsid|state aid", "sanitary",
              "technical barriers|technical regulation|standards", "intellectual property",
              "procurement", "services", NA),
  placebo = c(rep(FALSE, 9), TRUE))

# True shares among the 507 DESTA base treaties with an English, readable text (Lechner, 2026).
# Two-level provisions: only the substantive level counts as present.
desta_core_shares <- tibble::tibble(
  provision = desta_core$name[1:9],
  share = c(92.3, 86.0, 78.3, 74.3, 67.9, 61.7, 30.8, 19.5, 31.8),
  n = 507L)

# Six invented agreements between invented countries, for examples and tests (no real text).
art <- function(n, title, body) sprintf("Article %d\n%s\n\n%s\n", n, title, body)
blocks <- list(
  obj  = c("Objectives", "The Parties establish a free trade area. Its objectives are to expand trade in goods between them."),
  tar  = c("Elimination of customs duties", "Each Party shall eliminate customs duties on originating goods in accordance with Annex I."),
  saf  = c("Bilateral safeguard measures", "If imports of a product increase so as to cause serious injury to a domestic industry, the importing Party may suspend the reduction of duties for that product."),
  dump = c("Anti-dumping measures", "The Parties retain their rights and obligations under Article VI of GATT 1994 with regard to dumped imports."),
  sub  = c("Subsidies", "Neither Party shall grant export subsidies on agricultural goods traded between the Parties."),
  sps  = c("Sanitary and phytosanitary measures", "The Parties shall cooperate on food safety and on animal and plant health, and exchange information on their measures."),
  tbt  = c("Technical barriers to trade", "The Parties shall work towards the mutual recognition of conformity assessment of technical regulations."),
  ipr  = c("Protection of intellectual property", "Each Party shall grant adequate and effective protection of patents, trademarks and copyright."),
  proc = c("Government procurement", "Each Party shall give suppliers of the other Party national treatment in procurement by its central government entities."),
  serv = c("Trade in services", "Each Party shall accord national treatment and market access to services and service suppliers of the other Party in the sectors listed in Annex II."),
  ds   = c("Settlement of disputes", "Any dispute concerning the interpretation of this Agreement shall be referred to the Joint Committee. If it is not resolved within 60 days, either Party may request an arbitration panel."),
  jc   = c("Joint Committee", "A Joint Committee is established. It shall meet once a year and supervise the implementation of this Agreement, including Article 3."),
  eif  = c("Entry into force", "This Agreement shall enter into force on the first day of the second month after the Parties have notified each other."))
mk <- function(a, b, year, keys) {
  arts <- vapply(seq_along(keys), function(i) art(i, blocks[[keys[i]]][1], blocks[[keys[i]]][2]), "")
  paste0("FREE TRADE AGREEMENT BETWEEN ", toupper(a), " AND ", toupper(b), "\n\n",
         "The Republic of ", a, " and the Kingdom of ", b, ", desiring to strengthen their economic relations, ",
         "have agreed as follows:\n\n", paste(arts, collapse = "\n"), "\nDone at ", a, " City in ", year, ".")
}
spec <- list(
  c("Arland", "Belmar", 1998, "obj tar saf dump ds jc eif"),
  c("Corvia", "Dunmore", 2004, "obj tar saf dump sub sps tbt ds jc eif"),
  c("Estrel", "Falmouth", 2011, "obj tar saf dump sub sps tbt ipr proc serv ds jc eif"),
  c("Gorran", "Hallis", 1995, "obj tar dump jc eif"),
  c("Ister", "Jorvik", 2008, "obj tar saf sub sps ds jc eif"),
  c("Kelda", "Lunor", 2015, "obj tar saf dump sub sps tbt ipr serv ds jc eif"))
toy_agreements <- tibble::tibble(
  id = sprintf("toy%d", seq_along(spec)),
  description = vapply(spec, function(s) sprintf("the free trade agreement between %s and %s, signed in %s", s[1], s[2], s[3]), ""),
  text = vapply(spec, function(s) mk(s[1], s[2], s[3], strsplit(s[4], " ")[[1]]), ""))

usethis::use_data(desta_core, desta_core_shares, toy_agreements, overwrite = TRUE)
