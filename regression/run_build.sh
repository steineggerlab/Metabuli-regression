#!/bin/sh -ex

IN_INPUT="${DATADIR}/files_for_db/inclusion.txt"
EX_INPUT="${DATADIR}/files_for_db/exclusion.txt"
ACC2TAXID="${DATADIR}/files_for_db/test.accession2taxid"
TAXONOMY="${DATADIR}/files_for_db/taxonomy"
REF="${DATADIR}/reference/"

cd "${DATADIR}/files_for_db/"

"${METABULI}" build "${RESULTS}/inclusionDB" "${IN_INPUT}" "${TAXONOMY}" "${ACC2TAXID}" --threads 1 --max-ram 8

"${METABULI}" build "${RESULTS}/exclusionDB" "${EX_INPUT}" "${TAXONOMY}" "${ACC2TAXID}" --threads 1 --max-ram 8

"${METABULI}" build "${RESULTS}/inclusionDB-custom" "${IN_INPUT}" "${TAXONOMY}" "${ACC2TAXID}" --threads 1 --max-ram 8 \
    --space-mask 11101110111 --custom-metamer ${DATADIR}/files_for_db/reduced_15_pattern.txt

"${METABULI}" build "${RESULTS}/exclusionDB-custom" "${EX_INPUT}" "${TAXONOMY}" "${ACC2TAXID}" --threads 1 --max-ram 8 \
    --space-mask 11101110111 --custom-metamer ${DATADIR}/files_for_db/reduced_15_pattern.txt

cd "${BASE}"

## Evaluate

## 1. Compare built DBs with expected DBs.
## Both are in the kmer-lists layout; format 2 (default) also has dupBits.
CMP_NUM=16
ID_CNT=0

for pair in "inclusionDB:in" "inclusionDB-custom:in-custom" "exclusionDB:ex" "exclusionDB-custom:ex-custom"; do
    built="${RESULTS}/${pair%%:*}/kmer-lists/base"
    expected="${REF}/${pair##*:}/kmer-lists/base"
    for f in diffIdx dupBits info split; do
        if diff -q "${built}/${f}" "${expected}/${f}"; then
            ID_CNT=$((ID_CNT+1))
        fi
    done
done

## If ID_CNT is equal to CMP_NUM, the test is passed.
if [ "${ID_CNT}" -eq "${CMP_NUM}" ]; then
    echo "Test passed."
else
    echo "Test failed."
    exit 1
fi

awk -v actual="$ID_CNT" -v target="$CMP_NUM" \
    'BEGIN { print (actual == target) ? "GOOD" : "BAD"; print "Expected: ", target; print "Actual: ", actual; }' \
    > "${RESULTS}.report"

