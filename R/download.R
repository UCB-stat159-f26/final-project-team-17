# Download tables from the Berkeley Police Transparency Hub (ArcGIS).

CALLS_URL <- paste0(
  "https://services7.arcgis.com/vIHhVXjE1ToSg0Fz/arcgis/rest/services/",
  "callsforservice_csv/FeatureServer/0/query"
)


#' Download every row of an ArcGIS feature layer.
#'
#' The server returns at most a few thousand rows per request, so this
#' function asks for one page after another until the server says there are
#' no more rows.
#'
#' @param url The ".../FeatureServer/0/query" address of the layer.
#' @param page_size Number of rows to ask for in each request.
#' @param read_json Function that takes a URL and returns the parsed JSON
#'   response as a list. Tests replace it with a fake so that no internet is
#'   needed.
#' @param tries How many times to ask for a page before giving up. The
#'   server sometimes does not answer in time.
#' @return Data frame with one row per record and one column per attribute,
#'   in `ObjectId` order.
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
    page <- NULL
    for (attempt in seq_len(tries)) {
      page <- tryCatch(read_json(paste0(url, query)), error = function(e) e)
      if (!inherits(page, "error")) {
        break
      }
    }
    if (inherits(page, "error")) {
      stop("no answer after ", tries, " tries: ", conditionMessage(page))
    }
    if (!is.null(page$error)) {
      stop("ArcGIS returned an error: ", page$error$message)
    }
    rows <- page$features$attributes
    n_rows <- if (is.null(rows)) 0 else nrow(rows)
    if (n_rows > 0) {
      pages[[length(pages) + 1]] <- rows
    }
    offset <- offset + n_rows
    if (n_rows == 0 || !isTRUE(page$exceededTransferLimit)) {
      break
    }
  }
  dplyr::bind_rows(pages)
}
