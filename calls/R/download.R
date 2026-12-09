# Download tables from the Berkeley Police Transparency Hub (ArcGIS).

CALLS_URL <- paste0(
  "https://services7.arcgis.com/vIHhVXjE1ToSg0Fz/arcgis/rest/services/",
  "callsforservice_csv/FeatureServer/0/query"
)


#' Read one URL, trying again if the server does not answer in time
#'
#' @param url Character: the full request address.
#' @param read_json Function that reads a URL and returns parsed JSON.
#' @param tries Integer, at least 1: number of attempts.
#' @return The parsed response (a list).
read_with_retry <- function(url, read_json, tries) {
  stopifnot("tries must be at least 1" = tries >= 1)
  for (attempt in seq_len(tries)) {
    page <- tryCatch(read_json(url), error = identity)
    if (!inherits(page, "error")) {
      return(page)
    }
  }
  stop("no answer after ", tries, " tries: ", conditionMessage(page))
}


#' Download every row of an ArcGIS feature layer
#'
#' The server sends at most a few thousand rows per request, so the pages
#' are requested one after another until the server has no more rows.
#'
#' @param url Character: the ".../FeatureServer/0/query" address.
#' @param page_size Integer: rows per request.
#' @param read_json Function that reads a URL and returns parsed JSON. The
#'   tests pass a fake one, so they need no internet.
#' @param tries Integer: attempts per page before giving up.
#' @return Data frame with one row per record, in `ObjectId` order.
fetch_feature_layer <- function(url, page_size = 2000, read_json = jsonlite::fromJSON, tries = 3) {
  pages <- list()
  offset <- 0
  repeat {
    query <- paste0(
      "?where=1%3D1&outFields=*&orderByFields=ObjectId",
      "&resultOffset=", format(offset, scientific = FALSE),
      "&resultRecordCount=", format(page_size, scientific = FALSE),
      "&f=json"
    )
    page <- read_with_retry(paste0(url, query), read_json, tries)
    if (!is.null(page$error)) {
      stop("ArcGIS returned an error: ", page$error$message)
    }

    rows <- page$features$attributes
    if (is.null(rows) || nrow(rows) == 0) {
      break
    }
    pages <- c(pages, list(rows))
    offset <- offset + nrow(rows)
    if (!isTRUE(page$exceededTransferLimit)) {
      break
    }
  }
  dplyr::bind_rows(pages)
}
