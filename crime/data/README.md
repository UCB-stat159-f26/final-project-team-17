# Data provenance and analytical definitions

The fixed snapshot is **Berkeley PD Cases 2016 to Current**, ArcGIS item `2501f4e4924046afa2a2be6a685bc9b2`, published by `gis_apiservice_pd`.

- [Source item](https://www.arcgis.com/home/item.html?id=2501f4e4924046afa2a2be6a685bc9b2)
- [Official CSV endpoint](https://www.arcgis.com/sharing/rest/content/items/2501f4e4924046afa2a2be6a685bc9b2/data)
- [Crime Data hub](https://bpd-transparency-initiative-berkeleypd.hub.arcgis.com/pages/crimes)
- [City data limitations](https://berkeleyca.gov/safety-health/police/data-crime-calls-service-stops-and-use-force)

Downloaded on December 9, 2026. `source_manifest.json` records exact bytes, hashes, observation dates and source modification timestamp. `source_item_metadata.json` preserves the retrieved catalog metadata. Gzip compression is lossless and deterministic. `make check-data` verifies both compressed and uncompressed bytes offline. The normal pipeline never refreshes the source silently.

The CSV contains multiple statute rows per case. The analysis unit is a unique `Case Number`; records with the same ID must agree on occurrence timestamp, incident type and geographic fields before they are collapsed. Different statutes are not treated as additional incidents. Missing/invalid IDs, dates and unknown incident labels cause an error. Local occurrence calendar dates are read directly from the CSV; no UTC offset is applied to these naive timestamps.

`category_mapping.csv` explicitly maps all 41 source labels. RQ1 includes 27 selected categories in three **analytical** families; it excludes generic disturbances, administrative/missing-person/recovery records and unspecified traffic/municipal violations. These groupings are neither official UCR/NIBRS categories nor determinations that a recorded allegation was legally established. RQ2 focuses on the eight theft/burglary/vehicle-theft labels marked `include_spatial`; it does not claim to cover all property-related incidents. Original spellings are retained.

The main temporal windows are 2016-2019, 2020-2021 and 2022-2025. 2026 is retained in the audit but excluded from all principal comparisons. Every month having at least one record does **not** establish complete reporting. Zero cells for a category within a covered month represent no records of that category in this snapshot, not proven absence of crime. The equal-window sensitivity uses 2018-2019, 2020-2021 and 2022-2023.

Spatial analysis retains every nonmissing reported ZIP label among eligible cases; ZIPs are labels, not independently validated municipal boundaries. All source City values are BERKELEY, but that alone does not resolve unusual ZIP labels. No exact addresses are derived, geocoded or displayed. Shares use cases with usable ZIP labels; block-address missingness is audited separately and does not exclude a case with a ZIP. The baseline top-three list is selected only in 2016-2019, with alphabetical ZIP order breaking equal-count ties. The sensitivity restricting to the baseline top-eight ZIPs changes the denominator only and does not validate jurisdiction.

**Comparability limitation:** the City's information page explicitly cautions against comparison over time and disclaims accuracy/completeness. This module compares counts in one downloaded snapshot under consistent analytical rules; it cannot establish historical reporting comparability, population crime rates, or a COVID-19 causal effect. A temporal category audit can detect gaps but cannot certify that label definitions or enforcement practices were unchanged.

Data remain subject to the provider's terms and notices; the module's code license does not relicense the BPD data. Original public block addresses remain only in the source/cleaning data, not in report outputs.
