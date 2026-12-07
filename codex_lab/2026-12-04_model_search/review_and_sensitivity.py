"""Data audit, matched reference comparisons and geographic sensitivity."""
from search_ols import *
OUT2=ROOT/'review';OUT2.mkdir(exist_ok=True)
rows=np.arange(len(DATA))
reference_states={'original_six':(1,1,1,1,1,1,0),'user_snapshot':(5,1,1,0,1,2,0),'earlier_candidate':(5,1,1,1,1,2,0)}
records=[]
for label,responses in [('temperature',['Tdiff','Tdev']),('humidity',['RHdev','DPdev'])]:
    selected=json.loads((ROOT/'ols_search'/f'{label}_final_model.json').read_text())
    states={**reference_states,'final_formula_locked':tuple(selected['state'])}
    outer=fold_vector('outer_folds.csv')
    for name,state in states.items():
        for fold in sorted(set(outer)):
            rec,_=fit_state(state,rows[outer!=fold],rows[outer==fold],responses)
            for r in rec:r.update(family=name,fold=int(fold))
            records+=rec
pd.DataFrame(records).to_csv(OUT2/'reference_outer_predictions.csv',index=False)
f,s=score_predictions(records);f.to_csv(OUT2/'reference_outer_fold_scores.csv',index=False);s.to_csv(OUT2/'reference_outer_summary.csv',index=False)

# Repeated splits are a sensitivity check of locked formulas, not an independent
# test: final_formula_locked was selected using all observations' original CV.
repeats=pd.read_csv(ROOT/'repeat_folds.csv');repeat_records=[]
for repeat_id,mapping in repeats.groupby('repeat_id'):
    folds=np.array([dict(zip(mapping.row_id,mapping.fold))[int(i)] for i in DATA.row_id])
    for label,responses in [('temperature',['Tdiff','Tdev']),('humidity',['RHdev','DPdev'])]:
        selected=json.loads((ROOT/'ols_search'/f'{label}_final_model.json').read_text())
        states={**reference_states,'final_formula_locked':tuple(selected['state'])}
        for name,state in states.items():
            recs=[]
            for fold in sorted(set(folds)):
                rec,_=fit_state(state,rows[folds!=fold],rows[folds==fold],responses)
                for r in rec:r.update(family=name,fold=int(fold),repeat_id=int(repeat_id))
                recs+=rec
            ff,ss=score_predictions(recs);ss['repeat_id']=repeat_id;repeat_records.append(ss)
pd.concat(repeat_records,ignore_index=True).to_csv(OUT2/'repeated_split_summary.csv',index=False)

# Geographic blocked assessment reruns the complete inner-selection procedure.
order=np.argsort(DATA.lat.to_numpy(),kind='stable');spatial=np.empty(len(DATA),int)
for j,part in enumerate(np.array_split(order,5),start=1):spatial[part]=j
pd.DataFrame({'row_id':DATA.row_id,'fold':spatial}).to_csv(OUT2/'spatial_latitude_folds.csv',index=False)
spatial_records=[];spatial_selected=[]
for fold in range(1,6):
    train=rows[spatial!=fold];test=rows[spatial==fold]
    rng=np.random.default_rng(99400+fold); shuffled=rng.permutation(len(train));inner=np.empty(len(train),int)
    for j,part in enumerate(np.array_split(shuffled,4),start=1):inner[part]=j
    state,scorer=search(train,inner,['Tdiff','Tdev'])
    rec,model=fit_state(state,train,test,['Tdiff','Tdev'])
    for r in rec:r.update(family='spatial_nested_OLS',fold=fold)
    spatial_records+=rec
    spatial_selected.append(dict(fold=fold,inner_rMAE=scorer(state)[1],features=model['features']))
    print('Spatial outer fold',fold,'selected',model['features'],flush=True)
pd.DataFrame(spatial_records).to_csv(OUT2/'spatial_outer_predictions.csv',index=False)
ff,ss=score_predictions(spatial_records);ss.to_csv(OUT2/'spatial_summary.csv',index=False)
save_json(OUT2/'spatial_selections.json',spatial_selected)

raw=DATA[VARIABLES]
audit=dict(n_rows=len(DATA),missing_predictors=int(raw.isna().sum().sum()),
    nonfinite_predictors=int((~np.isfinite(raw.to_numpy())).sum()),
    duplicate_predictor_rows=int(raw.duplicated().sum()),
    duplicate_coordinates=int(DATA[['lat','lon']].duplicated().sum()),
    min_nearest_coordinate_degrees=None,
    correlation_Tdiff_Tdev=float(DATA.Tdiff.corr(DATA.Tdev)),
    zero_counts={v:int((DATA[v]==0).sum()) for v in VARIABLES},
    ranges={v:[float(DATA[v].min()),float(DATA[v].max())] for v in VARIABLES})
coords=DATA[['lat','lon']].to_numpy();distance=np.sqrt(((coords[:,None,:]-coords[None,:,:])**2).sum(2));np.fill_diagonal(distance,np.inf)
audit['min_nearest_coordinate_degrees']=float(distance.min())
save_json(OUT2/'data_audit.json',audit)
print('Data audit, matched references, repeats and spatial assessment complete.',flush=True)
