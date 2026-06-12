**************************************************************************************;
*  Adapted from VA_sample code.sas                                                   *;
*  Tests: PROC SQL multi-table joins (exact + left join for unmatched),              *;
*         PRXCHANGE regex cleaning, SPEDIS fuzzy county name matching,               *;
*         PROC SQL UNION, and PROC MEANS/PRINT reporting.                            *;
*  Mock data replaces the Excel sources so the bundle is self-contained.             *;
**************************************************************************************;

/* ---- Mock VAP_states: Veteran population by state and county (from VA Excel) ---- */
data VAP_states;
    length State $30 County $50;
    infile datalines;
    input State & $30. County & $50. Veteran_Population;
    datalines;
ALASKA          FAIRBANKS N. STAR        3245
ALASKA          ANCHORAGE                18750
ALASKA          JUNEAU                   1200
CALIFORNIA      LOS ANGELES              75300
CALIFORNIA      SAN DIEGO                62100
TEXAS           HARRIS                   42000
TEXAS           BEXAR                    36100
MISSOURI        STE. GENEVIEVE           1050
MISSOURI        ST. LOUIS CITY           8200
VIRGINIA        FAIRFAX                  28100
VIRGINIA        VIRGINIA BEACH CITY      35000
;
run;

/* ---- Mock MHI_states: Median Household Income by state and county (Census) ---- */
/* PRXCHANGE strips BOROUGH / COUNTY / PARISH labels as in the original script */
data MHI_states;
    length State_ID $30 County_ID_raw $70 County_ID $50;
    format Median_Household_Income COMMA15.;
    infile datalines;
    input State_ID & $30. County_ID_raw & $70. Median_Household_Income;
    County_ID = strip(prxchange('s/BOROUGH|CENSUS AREA|COUNTY|PARISH//', -1, upcase(County_ID_raw)));
    drop County_ID_raw;
    datalines;
ALASKA          FAIRBANKS NORTH STAR BOROUGH      72500
ALASKA          ANCHORAGE BOROUGH                 82000
ALASKA          JUNEAU                            81000
CALIFORNIA      LOS ANGELES COUNTY                68000
CALIFORNIA      SAN DIEGO COUNTY                  79000
TEXAS           HARRIS COUNTY                     59000
TEXAS           BEXAR COUNTY                      54000
MISSOURI        SAINTE GENEVIEVE COUNTY           53000
MISSOURI        ST. LOUIS CITY                    40000
VIRGINIA        FAIRFAX COUNTY                   121000
VIRGINIA        VIRGINIA BEACH CITY               69000
;
run;

****************************************************;
* Step 1 — exact name matches + find unmatched rows *;
****************************************************;

proc sql;
    /* exact inner join */
    create table joined1 as
    select m.State_ID as State, m.County_ID as County,
           m.Median_Household_Income, v.Veteran_Population
    from MHI_states as m inner join VAP_states as v
        on m.state_id = v.state and m.county_id = v.county;

    /* VAP rows that had no MHI match (different county spelling) */
    create table unmatchd1 as
    select v.State, v.County, v.Veteran_Population
    from VAP_states as v left join MHI_states as m
        on m.state_id = v.state and m.county_id = v.county
    where m.state_id is null;

    /* MHI rows that had no VAP match */
    create table unmatchd2 as
    select m.State_ID, m.County_ID, m.Median_Household_Income
    from MHI_states as m left join VAP_states as v
        on m.state_id = v.state and m.county_id = v.county
    where v.state is null;
quit;

****************************************************;
* Step 2 — fuzzy match using SPEDIS in a DATA step  *;
* (mirrors COMPGED logic from the original script)  *;
****************************************************;

data joined2;
    /* iterate over every unmatched MHI row */
    set unmatchd2;
    /* cross-join with unmatched VAP rows, same state only */
    do _i = 1 to _n_vap;
        set unmatchd1 point=_i nobs=_n_vap;
        if State_ID = State then do;
            _score = spedis(County, strip(County_ID));
            if _score le 50 then do;
                Veteran_Population = Veteran_Population;
                output;
            end;
        end;
    end;
    keep State_ID State County County_ID Median_Household_Income Veteran_Population;
    rename State_ID = State County_ID = County;
run;

/* Final table — union of exact and fuzzy matches */
proc sql;
    create table finaltable as
    select State, County, Median_Household_Income, Veteran_Population
    from joined2
    union
    select State, County, Median_Household_Income, Veteran_Population
    from joined1
    where Median_Household_Income ne .
    order by State, County;
quit;

/* ---- Reports ---- */
proc print data=finaltable;
    title "Veteran Population and Median Household Income by County";
    format Veteran_Population Median_Household_Income COMMA15.;
    var State County Median_Household_Income Veteran_Population;
run;

proc means data=finaltable n mean min max;
    title "Summary Statistics — Veteran Population and Median Household Income";
    var Veteran_Population Median_Household_Income;
run;
