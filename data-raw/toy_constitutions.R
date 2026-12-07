# Builds data/constitution_rights.rda, data/toy_constitutions.rda and data/toy_constitutions_coding.rda.
# The constitutions are invented (invented countries, invented text); they exist for examples and tests.
devtools::load_all()

constitution_rights <- categories(
  name = c("free_expression", "judicial_independence", "right_to_vote", "right_to_education",
           "free_press", "environment", "death_penalty_ban", "space_travel"),
  definition = c(
    "a guarantee of freedom of expression or freedom of speech",
    "a guarantee that courts and judges are independent",
    "a right of citizens to vote in elections",
    "a right to education",
    "a guarantee of freedom of the press or of the media",
    "a duty of the state to protect the environment",
    "a ban on the death penalty",
    "rules on travel to other planets"),
  heading = c("expression|speech", "judic|courts?\\b", "\\bvot|elections?\\b|suffrage", "education",
              "\\bpress\\b|\\bmedia\\b", "environment", "death penalty|capital punishment", NA),
  placebo = c(rep(FALSE, 7), TRUE))

blocks <- list(
  name = c("Name and territory", "The State of %s is a sovereign republic. Its territory is indivisible."),
  dign = c("Human dignity", "Human dignity is inviolable. All persons are equal before the law."),
  expr = c("Freedom of expression", "Everyone has the right to express opinions freely in speech, writing and images."),
  press = c("Freedom of the press", "Freedom of the press and of broadcasting is guaranteed. There shall be no censorship."),
  vote = c("Elections", "Every citizen who has reached the age of eighteen has the right to vote in free, equal and secret elections."),
  parl = c("Parliament", "Legislative power is vested in Parliament. Its members serve for four years."),
  head = c("Head of State", "The President represents the State abroad and signs the laws."),
  judi = c("Independence of the judiciary", "Judges are independent and subject only to the law. They may not be removed except by a court."),
  educ = c("Right to education", "Everyone has the right to education. Primary schooling is free and compulsory."),
  envi = c("Protection of the environment", "The State protects the natural foundations of life for present and future generations."),
  death = c("Abolition of the death penalty", "The death penalty is abolished."),
  amend = c("Amendment of this Constitution", "This Constitution may be amended by a two-thirds majority of Parliament."),
  eif = c("Entry into force", "This Constitution enters into force on the day after its publication."))

mk <- function(country, keys) {
  n_vote <- match("vote", keys)
  arts <- vapply(seq_along(keys), function(i) {
    b <- blocks[[keys[i]]]
    body <- sprintf(b[2], country)
    if (keys[i] == "amend" && !is.na(n_vote)) {
      body <- paste(body, sprintf("The right to vote under Article %d may not be restricted by an amendment.", n_vote))
    }
    sprintf("Article %d\n%s\n\n%s\n", i, b[1], body)
  }, "")
  paste0("CONSTITUTION OF THE REPUBLIC OF ", toupper(country), "\n\n",
         "We, the people of ", country, ", give ourselves this Constitution.\n\n",
         paste(arts, collapse = "\n"))
}

# Twenty invented countries. Which rights each constitution grants is drawn at random, with shares
# roughly as in real constitutions: nearly all protect expression, few ban the death penalty.
countries <- c("Arland", "Belmar", "Corvia", "Dunmore", "Estrel", "Falmouth", "Gorran", "Hallis", "Ister",
               "Jorvik", "Kelda", "Lunor", "Marrow", "Norvane", "Ostrel", "Pellan", "Quarry", "Rosmer",
               "Sallow", "Tervin")
share_of <- c(expr = 0.85, judi = 0.8, vote = 0.85, educ = 0.65, press = 0.55, envi = 0.45, death = 0.35)
set.seed(2026)
spec <- lapply(seq_along(countries), function(i) {
  granted <- names(share_of)[stats::runif(length(share_of)) < share_of]
  order <- c("name", "dign", "expr", "press", "vote", "parl", "head", "judi", "educ", "envi", "death", "amend", "eif")
  keys <- order[order %in% c("name", "parl", "head", "amend", "eif", if (i %% 3 != 0) "dign", granted)]
  c(countries[i], as.character(1950 + (i * 7) %% 70), paste(keys, collapse = " "))
})

toy_constitutions <- tibble::tibble(
  id = tolower(vapply(spec, `[`, "", 1)),
  description = vapply(spec, function(s) sprintf("the constitution of the Republic of %s, adopted in %s", s[1], s[2]), ""),
  text = vapply(spec, function(s) mk(s[1], strsplit(s[3], " ")[[1]]), ""))

key_of <- c(free_expression = "expr", judicial_independence = "judi", right_to_vote = "vote",
            right_to_education = "educ", free_press = "press", environment = "envi", death_penalty_ban = "death")
toy_constitutions_coding <- tidyr::expand_grid(doc = toy_constitutions$id, category = names(key_of))
toy_constitutions_coding$present <- mapply(function(d, p) {
  key_of[[p]] %in% strsplit(spec[[match(d, toy_constitutions$id)]][3], " ")[[1]]
}, toy_constitutions_coding$doc, toy_constitutions_coding$category)

usethis::use_data(constitution_rights, toy_constitutions, toy_constitutions_coding, overwrite = TRUE)
