////////////////////////
//Multi-level and Longitudinal Modelling Coursework
////////////////////////

// 0. Setting up

*Setting up working directory
cd "/Users/jeffreyfang/Desktop/ASMHI/Multi-level and Longitudinal Modelling/Assessment/"

*Open a log file
cap log close

log using Assignment_clean.log, replace


*Clear existing data, then load the Dataset
clear
use Socrates_assignment_dataset.dta

//******************
// Q1: Summarise patterns of missing data in the PANSS measure over time
//******************
	
	*Summarise missingness
	misstable summarize panss0 panss1 panss3 panss9 panss18
	
	*Summarise missing patterns 
	misstable patterns panss0 panss1 panss3 panss9 panss18
	
	
//******************
// Q2: Summarise binary outcome PANSS_remis over time by intervention/control
//******************	

	*Summarise binary outcome across time
	tabstat panss0remis panss1remis panss3remis panss9remis panss18remis, ///
    by(interven) stat(n sum mean) columns(variables)
	
	
//******************
// Q3: Summarise mean 
//******************

	*Summarise the Panss score across time
	tabstat panss0 panss1 panss3 panss9 panss18, by(interven) statistics(n, mean) columns(variables)
	
	*Change into long format
		*first, rename the baseline variables
		rename panss0 baseline
		rename panss0remis baseline_remis
		rename panss3 panss2
		rename panss9 panss3
		rename panss18 panss4
		rename panss3remis panss2remis
		rename panss9remis panss3remis
		rename panss18remis panss4remis
		
		*reshape the dataset
		reshape long panss panss@remis, i(idnumber) j(time)
		
		*recode the data into continuous 
		gen month=time
		recode month (1=1) (2=3) (3=9) (4=18)

		*save this data
		save Socrates_long.dta, replace
	
	*Graph it
	preserve
		collapse (mean) SALmean=panss (sd) SALsd=panss (count) SALcount=panss, by(month interven)
		gen upper=SALmean+1.96*(1/sqrt(SALcount))*SALsd
		gen lower=SALmean-1.96*(1/sqrt(SALcount))*SALsd
		gen time1=month-0.02
		gen time2=month+0.02
		twoway (connected SALmean time1 if interven==0, mlabel(SALmean)) (connected SALmean time2 if interven==1, mlabel(SALmean)) (rcap lower upper time1 if interven==0, blcolor(black)) (rcap lower upper time2 if interven==1, blcolor(red)), legend(order(1 "Control" 2 "Intervention")) /*
		*/xlab(1 3 9 18) title("Mean PANSS over Time")
	restore
	
//******************
// Q4: Building Mixed Effect Model
//******************	

		*check encoded variables
		codebook interven sex episode substmis
	
	*--------------------------- model building --------------------------------------------------*

	*Build Random Intercept Model
	mixed panss i.interven##c.month baseline || idnumber:, mle
	*calculate ICC
	estat icc
		*save result
		estimates store model1
	
	*Build Random Slope Model
	mixed panss i.interven##c.month baseline || idnumber:month, cov(unstr) mle
	*calculate ICC
	estat icc
		*store result
		estimates store model2
	
	*--------------------------- likelihood testing between 2 models --------------------------------------------------*
	*is random slope better than random intercept? 
	lrtest model1 model2
	
	*--------------------------- Visualising Random Slope --------------------------------------------------*
	*can we visually confirm if the random slope is much different from random intercept?
	predict pred_rslope if e(sample), fitted
	sort idnumber month
	twoway (line pred_rslope month, connect(ascending)), by(interven) xlab(1 3 9 18)
	
	*-------------------------- Assessing Model Assumptions ----------------------------------------------------------------*
	
	*Is effect of time on panss non-linear
	gen month2 = month*month
	mixed panss i.interven##c.month baseline month2 || idnumber:month, cov(unstr) mle
	
	*Assumption of residual distribution across 2 levels
	mixed panss i.interven##c.month month2 baseline || idnumber:month, cov(unstr) mle
		
		*residual distribution for level 1 (each patient)
		predict residual, residual
		graph box residual, ytitle("Distribution of Residuals") title("Overall Level 1 Residual")
		
		*checking if within each patinet, residual distribution for each month
		graph box residual, over(month) title("Residual over time")

		*checking residual distribution for each treatment
		graph box residual, by(interven) title("Residual by Treatment")
		
		*intercept/slope distribution for level 2
		predict r_slope r_intercept, reffects
		graph box r_slope if month==3, ytitle("Distribution of Random Slope") title("Random Slope Distribution")
		graph box r_intercept if month==3, ytitle("Distribution of Random Intercept") title("Random Intercept Distribution")
		
		*checking for homoscedacity at level 1 residuals 
		predict pred_rintercept if e(sample), fitted
		scatter residual pred_rintercept, title("Residual - Fitted Value Plot")
		
		

	
	*--------------------------- estimating the result --------------------------------------------------*
	
	*for the final model, center the time point to month 18
	gen cent_month_18=month-18
	gen cent_month_18_sq = cent_month_18*cent_month_18
	
	*this is the final model that is chosen
	mixed panss i.interven##c.cent_month_18 cent_month_18_sq baseline || idnumber:month, cov(unstr) mle vce(robust)
	estat icc

	
	*--------------------------- graphical respresentation --------------------------------------------------*

	mixed panss i.interven##c.month month2 baseline || idnumber:month, cov(unstr) mle
	
	margins interven, at(month=(1 3 9 18))
	
	marginsplot, title("Predicted PANSS Trajectories by Group") ytitle("Predicted PANSS Score") xtitle("Month")
	

//******************
// Q5: Building Logistic Mixed Effect Model
//******************	
	
	*build the random intercept model 
	melogit panssremis interven##c.month month2 baseline_remis || idnumber:, intpoints(30) or
	estat icc
		*save result
		estimates store model3
	
	*build the random slope model
	melogit panssremis interven##c.month month2 baseline_remis || idnumber:month, intpoints(30) or
	estat icc
		*save result
		estimates store model4
		
	*likelihood ratio test 
	lrtest model3 model4
		
	*final model + estimating the result
	*centre time to month 9 
	gen cent_month_9=month-9
	gen cent_month_9_sq=cent_month_9*cent_month_9

	*final model result
	melogit panssremis interven##c.cent_month_9 cent_month_9_sq baseline_remis || idnumber:month, intpoints(30) or
	estat icc
	
	*Checking Assumptions: Distribution of Level 2 randome intercepts + slopes
	*intercept/slope distribution for level 2
	predict logis_r_slope logis_r_intercept, reffects
	
	graph box logis_r_slope if month==3, ytitle("Distribution of Random Slope") title("Random Slope Distribution")
	graph box logis_r_intercept if month==3, ytitle("Distribution of Random Intercept") title("Random Intercept Distribution")
	
	
	*Graphical Display
	melogit panssremis interven##c.month baseline_remis || idnumber:month, intpoints(30) or

	margins interven, at(month=(1 3 9 18)) 
	marginsplot, ytitle("Predicted Probability of Remission") xtitle("Month") ///
	legend(label(1 "Control") label(2 "Intervention")) title("Remission Trajectories")
	
//******************
// Q6: Estimating using GEE
//******************	

	* fit using exchangeable covariance structure
	xtset idnumber month
	xtgee panssremis interven c.month month2 baseline_remis, family(binomial) link(logit) corr(exchangeable) eform
	
		* using robust SEs
		xtgee panssremis interven c.month month2 baseline_remis, family(binomial) link(logit) corr(exchangeable) eform robust
	
		* the correlation matrix
		xtcorr
		
	* try using unstructured covariance structure
	xtgee panssremis interven c.month month2 baseline_remis, family(binomial) link(logit) corr(unstructured) eform

		* using robust SEs 
		xtgee panssremis interven c.month month2 baseline_remis, family(binomial) link(logit) corr(unstructured) eform robust
	
		* the correlation matrix
		xtcorr
		
	*final model: using exchangeable covariance structure
	xtgee panssremis interven c.month month2 baseline_remis, family(binomial) link(logit) corr(exchangeable) eform robust

	xtcorr
	
	
	
//******************
// Q7: Compare models 
//******************
	
	
//******************
// Q8: Other Clustering Effect
//******************	

		*check if there is cross random effect
		tabulate centre therapis

		*check if any therapis is assigned to control 
		tabulate interven therapis
		
		*Building the model
		mixed panss i.interven##c.month month2 || centre: || therapis:interven, nocons || idnumber:month, cov(unstr) mle
	
//******************
// Q9: Survival Analysis
//******************		
clear
use "/Users/jeffreyfang/Desktop/ASMHI/Multi-level and Longitudinal Modelling/Assessment/Socrates_assignment_dataset.dta"


*-------------------------- Formatting the Dataset ----------------------------------------------------------------*	
	
	*First, see how many non-monotonic data will be dropped
	misstable patterns panss0 panss1 panss3 panss9 panss18

	*Create a variable that flag non-monotonic missingness
		* 1. Create a baseline flag
		gen intermittent = 0

		* 2. Flag if panss1 is missing, but they came back for 3, 9, or 18 months
		replace intermittent = 1 if missing(panss1) & (!missing(panss3) | !missing(panss9) | !missing(panss18))

		* 3. Flag if panss3 is missing, but they came back for 9 or 18 months
		replace intermittent = 1 if missing(panss3) & (!missing(panss9) | !missing(panss18))

		* 4. Flag if panss9 is missing, but they came back for 18 months
		replace intermittent = 1 if missing(panss9) & (!missing(panss18))
	
	*Select only the data with full data or monotonic missingness
		* Keep only the monotonic participants
		keep if intermittent == 0

		* Drop the flag since you no longer need it
		drop intermittent
	
		*Check only monotonic missing data + full data is included
		misstable patterns panss0 panss1 panss3 panss9 panss18
	
	*Create a variable that is time-to-drop out
		* 1. Initialize the new variable with missing values
		gen time_to_dropout = .

		* 2. If panss1 (6 weeks) is missing, they dropped out at 1.5 months
		replace time_to_dropout = 1.5 if missing(panss1)
	
		* 3. If panss3 is missing but they were there for panss1, dropout time is 3
		replace time_to_dropout = 3 if missing(panss3) & !missing(panss1)

		* 4. If panss9 is missing but they were there for panss3, dropout time is 9
		replace time_to_dropout = 9 if missing(panss9) & !missing(panss3)

		* 5. If panss18 is missing but they were there for panss9, dropout time is 18
		replace time_to_dropout = 18 if missing(panss18) & !missing(panss9)
	
		* 6. Handle the Completers: If panss18 is NOT missing, they stayed the whole time
		replace time_to_dropout = 18 if !missing(panss18)
		
	*Create the censoring variable
		gen dropout_event = .

		* Code as 1 (Event) if dropout happened
		replace dropout_event = 1 if missing(panss18)

		* Code as 0 (Censored/Completed) if all data is collected
		replace dropout_event = 0 if !missing(panss18)
		
*-------------------------- Plotting the Graph ----------------------------------------------------------------*	
	
	*setting the survival dataset
	stset time_to_dropout, failure(dropout_event) id(idnumber)
	
	*Plotting the KMC
	sts graph, ytitle(probability of survival) xlab(1 3 9 18) ci by(interven) 
	
	*Carrying out Log-Rank Test
	sts test interven, logrank
	

//******************
// Q10: Joint Analysis
//******************		
	
	*convert the data with only monotonic missingness into long form data
	*this time, include baseline as time point 0
		rename panss3 panss2
		rename panss9 panss3
		rename panss18 panss4
		rename panss3remis panss2remis
		rename panss9remis panss3remis
		rename panss18remis panss4remis
		
		*reshape the dataset
		reshape long panss panss@remis, i(idnumber) j(time)
		
		*recode the data into continuous 
		gen month=time
		recode month (0=0) (1=1) (2=3) (3=9) (4=18)
	
	*then, create the start/stop column for each row
	*Create the correct format for stjm models
	drop if panss==.
	
	bys idnumber: gen start = month
	bys idnumber: gen stop = start[_n+1]
	gen event = 0
	bys idnumber: replace stop = time_to_dropout if _n==_N
	bys idnumber: replace event = dropout_event if _n==_N
	
	save Socrates_joint.dta, replace

	*building the model 
	stset stop, enter(start) failure(event=1) id(idnumber)
	
	gen interven_month = interven * month
	
	stjm panss interven, panel(idnumber) ffp(1) timeinteraction(interven) survm(w) survcov(interven) intassociation nocurrent gh(10)

	

	
	
	
log close
