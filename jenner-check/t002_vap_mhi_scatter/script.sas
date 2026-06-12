**************************************************************************************;
*  Adapted from VA_sample code.sas                                                   *;
*  Tests: PROC SGPLOT scatter with log-scale axes (noautolegend),                   *;
*         PROC SGPANEL panelby with multi-column layout and log axes.                *;
*  Mock finaltable with 3 states (9 counties) substitutes the Excel sources.        *;
**************************************************************************************;

/* ---- Mock finaltable: 3 states, 3 counties each ---- */
data finaltable;
    length State $30 County $50;
    format Veteran_Population COMMA15. Median_Household_Income COMMA15.;
    input State $ 1-20 County $ 21-50 Median_Household_Income Veteran_Population;
    datalines;
ALASKA               ANCHORAGE                      82000  18750
ALASKA               FAIRBANKS NORTH STAR           72500   3245
ALASKA               JUNEAU                         81000   1200
CALIFORNIA           LOS ANGELES                    68000  75300
CALIFORNIA           SAN DIEGO                      79000  62100
CALIFORNIA           ORANGE                         86000  31400
VIRGINIA             FAIRFAX                       121000  28100
VIRGINIA             VIRGINIA BEACH CITY            69000  35000
VIRGINIA             ARLINGTON                     115000  11200
;
run;

********************************;
* Exploratory analysis: Graphs *;
********************************;

ods graphics on;
ods listing;

proc sgplot data=finaltable noautolegend;
    scatter x=median_household_income y=Veteran_Population;
    xaxis grid type=log label="Median Household Income of the county (Log)";
    yaxis grid type=log label="Veteran Population of the county (Log)";
    title "Association of the population of the veterans and the median household income of the counties across the US";
run;

PROC SGPANEL data=finaltable aspect=1;
    panelby state / colheaderpos=top columns=3 rows=1 skipemptycells;
    scatter X=median_household_income Y=Veteran_Population;
    colaxis type=log label="Median Household Income of the county (Log)";
    rowaxis type=log label="Veteran Population of the county (Log)";
    title "Association of the population of the veterans and the median household income of the counties in each state";
RUN;
