#!/bin/sh -ex

FASTA1="${DATADIR}/reads/ERR9594652_5000_1.fna"
FASTA2="${DATADIR}/reads/ERR9594652_5000_2.fna"
FASTQ1="${DATADIR}/reads/ERR9594652_5000_1.fq"
FASTQ2="${DATADIR}/reads/ERR9594652_5000_2.fq"
DB="${DATADIR}/reference/ex"
DB2="${DATADIR}/reference/ex-custom"


## Paired-end FASTA
"${METABULI}" classify "${FASTA1}" "${FASTA2}" "${DB}" "${RESULTS}" "fasta_paired" --max-ram 6 --threads 1 
"${METABULI}" classify "${FASTA1}" "${FASTA2}" "${DB2}" "${RESULTS}" "fasta_paired_custom" --max-ram 6 --threads 1

## Paired-end FASTQ
"${METABULI}" classify "${FASTQ1}" "${FASTQ2}" "${DB}" "${RESULTS}" "fastq_paired" --max-ram 6 --threads 1
"${METABULI}" classify "${FASTQ1}" "${FASTQ2}" "${DB2}" "${RESULTS}" "fastq_paired_custom" --max-ram 6 --threads 1

## Single-end FASTA
"${METABULI}" classify --seq-mode 1 "${FASTA1}" "${DB}" "${RESULTS}" "fasta_single" --max-ram 6 --threads 1
"${METABULI}" classify --seq-mode 1 "${FASTA1}" "${DB2}" "${RESULTS}" "fasta_single_custom" --max-ram 6 --threads 1

## Single-end FASTQ
"${METABULI}" classify --seq-mode 1 "${FASTQ1}" "${DB}" "${RESULTS}" "fastq_single" --max-ram 6 --threads 1
"${METABULI}" classify --seq-mode 1 "${FASTQ1}" "${DB2}" "${RESULTS}" "fastq_single_custom" --max-ram 6 --threads 1


## Evaluate results

## 1. Compare FASTA and FASTQ results.
CMP_NUM=2
ID_CNT=0

## Compare results between paired-end FASTA and FASTQ.
if diff -q "${RESULTS}/fasta_paired_report.tsv" "${RESULTS}/fastq_paired_report.tsv"; then
    ID_CNT=$((ID_CNT+1))
fi

## Compare results between single-end FASTA and FASTQ.
if diff -q "${RESULTS}/fasta_single_report.tsv" "${RESULTS}/fastq_single_report.tsv"; then
    ID_CNT=$((ID_CNT+1))
fi

## If ID_CNT is equal to CMP_NUM, the test is passed.
if [ "${ID_CNT}" -eq "${CMP_NUM}" ]; then
    echo "Test passed."
else
    echo "Test failed."
    exit 1
fi

## 2. Compare recall and precision.
TARGET="77.2400 1.0000 73.0000 1.0000" # paired-end Recall, paired-end Precision, single-end Recall, single-end Precision

PE_RECALL=$(grep -w 227984 "${RESULTS}/fasta_paired_report.tsv" | awk '{print $1}')
PE_CLASSIFIED=$(head -n 3 "${RESULTS}/fasta_paired_report.tsv" | tail -n 1 | awk '{print $1}')
PE_PRECISION=$(echo "scale=4; ${PE_RECALL}/${PE_CLASSIFIED}" | bc)

SG_RECALL=$(grep -w 227984 "${RESULTS}/fasta_single_report.tsv" | awk '{print $1}')
SG_CLASSIFIED=$(head -n 3 "${RESULTS}/fasta_single_report.tsv" | tail -n 1 | awk '{print $1}')
SG_PRECISION=$(echo "scale=4; ${SG_RECALL}/${SG_CLASSIFIED}" | bc)

ACTUAL="${PE_RECALL} ${PE_PRECISION} ${SG_RECALL} ${SG_PRECISION}"


TARGET_CUSTOM="85.4800 1.0000 82.5600 1.0000" # paired-end Recall, paired-end Precision, single-end Recall, single-end Precision

PE_RECALL_CUSTOM=$(grep -w 227984 "${RESULTS}/fasta_paired_custom_report.tsv" | awk '{print $1}')
PE_CLASSIFIED_CUSTOM=$(head -n 3 "${RESULTS}/fasta_paired_custom_report.tsv" | tail -n 1 | awk '{print $1}')
PE_PRECISION_CUSTOM=$(echo "scale=4; ${PE_RECALL_CUSTOM}/${PE_CLASSIFIED_CUSTOM}" | bc)

SG_RECALL_CUSTOM=$(grep -w 227984 "${RESULTS}/fasta_single_custom_report.tsv" | awk '{print $1}')
SG_CLASSIFIED_CUSTOM=$(head -n 3 "${RESULTS}/fasta_single_custom_report.tsv" | tail -n 1 | awk '{print $1}')
SG_PRECISION_CUSTOM=$(echo "scale=4; ${SG_RECALL_CUSTOM}/${SG_CLASSIFIED_CUSTOM}" | bc)

ACTUAL_CUSTOM="${PE_RECALL_CUSTOM} ${PE_PRECISION_CUSTOM} ${SG_RECALL_CUSTOM} ${SG_PRECISION_CUSTOM}"

awk -v actual="$ACTUAL" -v target="$TARGET" \
    'BEGIN { print (actual >= target) ? "GOOD" : "BAD"; print "Expected: ", target; print "Actual  : ", actual; }' \
    > "${RESULTS}.report"


awk -v actual="$ACTUAL_CUSTOM" -v target="$TARGET_CUSTOM" \
    'BEGIN { print (actual >= target) ? "GOOD" : "BAD"; print "Expected: ", target; print "Actual  : ", actual; }' \
    >> "${RESULTS}.report"



