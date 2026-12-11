# Data source

Verizon RISK Team and VERIS community contributors. VERIS Community Database, commit f6f98c00f66ab35f5b49977a5852ce94a5bb31d1.

https://github.com/vz-risk/VCDB/tree/f6f98c00f66ab35f5b49977a5852ce94a5bb31d1

The CSV snapshot contains 61 positive-loss finance-and-insurance records and 11 source fields. All 61 rows were checked against the original JSON records, including amount, currency, year, employee category, and six action flags. The second CSV maps these incident IDs to public institution names and original record filenames. Source filenames can differ from the incident IDs stored inside them.

`scripts/analysis.R` keeps 35 USD records, then 28 with known year and size, and excludes two records: F61D6C46-14A7-42B2-8AD4-3808270BF631 is an annual cybersecurity budget; 2B6947F8-AFFA-41D2-9140-CC67CCC2FC9A is a fine unrelated to the described disclosure event. The final 26-record sample uses nominal USD. No inflation adjustment or replacement of missing amounts is used.

For grouped validation, Wells Fargo, Wells Fargo Bank, and Wells Fargo & Company share one group. Citibank, N.A. and Citigroup Inc share another. All other source institution names remain separate. This produces 22 groups. It does not guarantee that every related event has been identified.

Adapted data and institution mapping: CC BY-SA 4.0.
https://creativecommons.org/licenses/by-sa/4.0/
