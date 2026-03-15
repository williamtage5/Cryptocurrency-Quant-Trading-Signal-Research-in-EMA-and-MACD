# Analyze Daily Data

## 01. Read Data and calculate the rtn


```q
dailyPath: `$"E:/Learning_journal_at_CUHK/FTEC5530_Quantitative and Algorithmic Trading/Computational Project/crypto_daily.csv";

dailyData: ("SDTFFFFF"; enlist ",") 0: dailyPath;

/ asc the data
dailyData: `sym`date`time xasc dailyData;

/ calculate the rtn by the close price
dailyData: update rtn: -1 + close % prev close by sym from dailyData;
```


```q
\c 500 500
5#dailyData
```




    sym     date       time         open    high    low     close   volume   rtn        
    ------------------------------------------------------------------------------------
    BTCUSDT 2017.08.17 00:00:00.000 4261.48 4485.39 4200.74 4285.08 795.1504            
    BTCUSDT 2017.08.18 00:00:00.000 4285.08 4371.52 3938.77 4108.37 1199.888 -0.04123844
    BTCUSDT 2017.08.19 00:00:00.000 4108.37 4184.69 3850    4139.98 381.3098 0.007694049
    BTCUSDT 2017.08.20 00:00:00.000 4120.98 4211.08 4032.62 4086.29 467.083  -0.01296866
    BTCUSDT 2017.08.21 00:00:00.000 4069.13 4119.62 3911.79 4016    691.7431 -0.01720142





```q
/ statictic the data
select count_i: count i, start_date: min date, end_date: max date by sym from dailyData
```




    sym    | count_i start_date end_date  
    -------| -----------------------------
    BTCUSDT| 3115    2017.08.17 2026.02.25
    ETHUSDT| 3115    2017.08.17 2026.02.25




## 02. Define and activate the function of metric of MA EMA MACD


```q
MA:{[x;n] n mavg x};

/ EMA shows the different of weight of history data and current data
/ we use inner definition in KDB to calculate EMA, the different weight is defined as (n+1)/2
EMA:{[x;n] ema[2%(n+1);x]};

/ MACD
/ MACD finally will be a number, the cross signal is the signal when we judge, but the MACD number itself can be the signal itself
MACD:{[x;nFast;nSlow;nSig] 
    diff: EMA[x;nFast] - EMA[x;nSlow]; 
    sig: EMA[diff;nSig]; 
    diff - sig
 };
```


```q
/calculate
testData: update 
    emaFast: EMA[close; 12], 
    emaSlow: EMA[close; 26], 
    macd_hist: MACD[close; 12; 26; 9] 
    by sym from dailyData
```


```q
5#testData
```




    sym     date       time         open    high    low     close   volume   rtn         emaFast  emaSlow  macd_hist
    ----------------------------------------------------------------------------------------------------------------
    BTCUSDT 2017.08.17 00:00:00.000 4261.48 4485.39 4200.74 4285.08 795.1504             4285.08  4285.08  0        
    BTCUSDT 2017.08.18 00:00:00.000 4285.08 4371.52 3938.77 4108.37 1199.888 -0.04123844 4257.894 4271.99  -11.27722
    BTCUSDT 2017.08.19 00:00:00.000 4108.37 4184.69 3850    4139.98 381.3098 0.007694049 4239.753 4262.212 -15.71141
    BTCUSDT 2017.08.20 00:00:00.000 4120.98 4211.08 4032.62 4086.29 467.083  -0.01296866 4216.144 4249.181 -21.03192
    BTCUSDT 2017.08.21 00:00:00.000 4069.13 4119.62 3911.79 4016    691.7431 -0.01720142 4185.352 4231.908 -27.64047





```q
-5#testData
```




    sym     date       time         open    high    low     close   volume   rtn          emaFast  emaSlow  macd_hist
    -----------------------------------------------------------------------------------------------------------------
    ETHUSDT 2026.02.21 00:00:00.000 1968.88 1995.56 1955.62 1973.35 179173.8 0.002270326  2019.5   2207.432 29.09124 
    ETHUSDT 2026.02.22 00:00:00.000 1973.35 1983.13 1935    1957.82 155325.6 -0.007869866 2010.011 2188.943 30.47348 
    ETHUSDT 2026.02.23 00:00:00.000 1957.82 1958.33 1837.13 1856.3  547359.5 -0.05185359  1986.363 2164.302 25.17272 
    ETHUSDT 2026.02.24 00:00:00.000 1856.3  1869.58 1800    1851.94 438064   -0.002348758 1965.682 2141.164 22.10419 
    ETHUSDT 2026.02.25 00:00:00.000 1851.95 2148.39 1846.74 2057.48 682979.4 0.1109863    1979.805 2134.966 33.9406  




## 03. Define the Signal function of EMA and MACD and the general backbaset function

the function of signal calculation depends on the calculation function above, the outcome of that piplined into the signal function.

### Signal Generation

Because the signal of EMA and MACD are all genrated by crossing, so the signal generation function will be the same.


```q
/ EMA
/ m supposed to be the EMA FAST minuse EMA SLOW
EMA_signal:{[m]
    m: update signalside:?[signal>0;1i;-1i], j:sums 1^i - prev i by sym from m;
    m: update signalidx:fills ?[0= deltas signalside;0N;j] by sym from m;
    update n:sums abs signalside, signaltime:first time by sym,signalidx from m
 };
```


```q
/ MACD Signal
/ the number of MACD is actually the minuse outcome of FAST and SLOW line, so actually the cross can be defined as the difference compared to 0
/ m supposed to be the MACD number from MACD function, which is diff - sig
MACD_signal:{[m]
    m: update signalside:?[signal>0;1i;-1i], j:sums 1^i - prev i by sym from m;
    m: update signalidx:fills ?[0= deltas signalside;0N;j] by sym from m;
    update n:sums abs signalside, signaltime:first time by sym,signalidx from m
 };
/ ?是筛选，fills是填充空值，以前一个非空值进行填充
/ 1i中的i代表32位整数， 1^i代表空值用1填充，ON代表空值
/ n:sums abs signalside是为了在这个区间持续的第几天，sums计算运行中的累计值。
/ 整体的流程是1、找到变换点 2、标记变换点区间 3、找到变换点的第一个点的索引值
/ 传入的是一个表，要有signal列，输出是一个表，带有 signaltime 的一个表
```

### Backbastet fuction

When the signal of buy(+1) and sell(-1) are defined, the backbasket function can be the same.


```q
/EMA
/传入的是一个表，带有open 
EMA_cross_signal_bench:{[m]
    / 在传入的全量数据 m 上，提前计算统一的入场价 (避免未来函数)
    m: update pxenter: next open by sym from m;

    / 选出每次交易的建仓点 (n=1)
    r: select from EMA_signal[m] where n=1, 1 = abs signalside;
    
    / 把每个币种的最后一条记录强行塞进去，用来进行“强制平仓”
    r: r upsert 0!select by sym from m; 

    / 计算收益(bps)、出场价(pxexit)和持仓周期(nholds)
    r: update bps: 10000 * signalside * -1 + pxexit % pxenter, nholds: (next j) - j by sym 
       from update pxexit: next pxenter by sym from `sym`time xasc r;
       
    / 清理掉作为辅助用的最后一行强制平仓记录
    delete from r where null signalside
 };
```


```q
/MACD
/传入的是一个表，带有open 
MACD_cross_signal_bench:{[m]
    / 在传入的全量数据 m 上，提前计算统一的入场价 (避免未来函数)
    m: update pxenter: next open by sym from m;

    / 选出每次交易的建仓点 (n=1)
    r: select from MACD_signal[m] where n=1, 1 = abs signalside;
    
    / 把每个币种的最后一条记录强行塞进去，用来进行“强制平仓”
    r: r upsert 0!select by sym from m; 

    / 计算收益(bps)、出场价(pxexit)和持仓周期(nholds)
    r: update bps: 10000 * signalside * -1 + pxexit % pxenter, nholds: (next j) - j by sym 
       from update pxexit: next pxenter by sym from `sym`time xasc r;
       
    / 清理掉作为辅助用的最后一行强制平仓记录
    delete from r where null signalside
 };
```

### Call for Signal and backbasket function


```q
/ call for EMA
5#update signal:emaFast - emaSlow from testData
```




    sym     date       time         open    high    low     close   volume   rtn         emaFast  emaSlow  macd_hist signal   
    --------------------------------------------------------------------------------------------------------------------------
    BTCUSDT 2017.08.17 00:00:00.000 4261.48 4485.39 4200.74 4285.08 795.1504             4285.08  4285.08  0         0        
    BTCUSDT 2017.08.18 00:00:00.000 4285.08 4371.52 3938.77 4108.37 1199.888 -0.04123844 4257.894 4271.99  -11.27722 -14.09652
    BTCUSDT 2017.08.19 00:00:00.000 4108.37 4184.69 3850    4139.98 381.3098 0.007694049 4239.753 4262.212 -15.71141 -22.45857
    BTCUSDT 2017.08.20 00:00:00.000 4120.98 4211.08 4032.62 4086.29 467.083  -0.01296866 4216.144 4249.181 -21.03192 -33.03706
    BTCUSDT 2017.08.21 00:00:00.000 4069.13 4119.62 3911.79 4016    691.7431 -0.01720142 4185.352 4231.908 -27.64047 -46.55573





```q
EMA_result: EMA_cross_signal_bench[update signal:emaFast - emaSlow from testData];
```


```q
5#EMA_result
```




    sym     date       time         open    high    low     close    volume   rtn            emaFast  emaSlow  macd_hist signal    pxenter  signalside j   signalidx n signaltime   pxexit   bps       nholds
    ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
    BTCUSDT 2017.08.17 00:00:00.000 4261.48 4485.39 4200.74 4285.08  795.1504                4285.08  4285.08  0         0         4285.08  -1         1   1         1 00:00:00.000 4353.65  -160.0203 11    
    BTCUSDT 2017.08.28 00:00:00.000 4310.01 4399.82 4124.54 4386.69  603.8416 0.01779114     4255.528 4247.977 24.86595  7.551203  4353.65  1          12  12        1 00:00:00.000 4208.6   -333.1687 14    
    BTCUSDT 2017.09.11 00:00:00.000 4153.62 4334.43 4098.91 4208.47  699.9891 0.01890872     4350.393 4354.085 -40.05674 -3.69236  4208.6   -1         26  26        1 00:00:00.000 4400     -454.7831 20    
    BTCUSDT 2017.10.01 00:00:00.000 4378.49 4406.52 4240.04 4378.48  726.9637 -6.851646e-006 4086.48  4060.313 85.68356  26.16752  4400     1          46  46        1 00:00:00.000 13477.98 20631.77  105   
    BTCUSDT 2018.01.14 00:00:00.000 14210   14339.5 12569.2 13474.99 17017.89 -0.05172484    14420.64 14499.65 -253.6367 -79.01742 13477.98 -1         151 151       1 00:00:00.000 10439.02 2254.759  38    





```q
/ call for MACD
5#update signal:macd_hist from testData
```




    sym     date       time         open    high    low     close   volume   rtn         emaFast  emaSlow  macd_hist signal   
    --------------------------------------------------------------------------------------------------------------------------
    BTCUSDT 2017.08.17 00:00:00.000 4261.48 4485.39 4200.74 4285.08 795.1504             4285.08  4285.08  0         0        
    BTCUSDT 2017.08.18 00:00:00.000 4285.08 4371.52 3938.77 4108.37 1199.888 -0.04123844 4257.894 4271.99  -11.27722 -11.27722
    BTCUSDT 2017.08.19 00:00:00.000 4108.37 4184.69 3850    4139.98 381.3098 0.007694049 4239.753 4262.212 -15.71141 -15.71141
    BTCUSDT 2017.08.20 00:00:00.000 4120.98 4211.08 4032.62 4086.29 467.083  -0.01296866 4216.144 4249.181 -21.03192 -21.03192
    BTCUSDT 2017.08.21 00:00:00.000 4069.13 4119.62 3911.79 4016    691.7431 -0.01720142 4185.352 4231.908 -27.64047 -27.64047





```q
MACD_result: MACD_cross_signal_bench[update signal:macd_hist from testData];
```


```q
5# MACD_result
```




    sym     date       time         open    high    low     close   volume   rtn          emaFast  emaSlow  macd_hist  signal     pxenter signalside j  signalidx n signaltime   pxexit  bps       nholds
    -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
    BTCUSDT 2017.08.17 00:00:00.000 4261.48 4485.39 4200.74 4285.08 795.1504              4285.08  4285.08  0          0          4285.08 -1         1  1         1 00:00:00.000 4280.71 10.19818  8     
    BTCUSDT 2017.08.25 00:00:00.000 4316.01 4453.91 4247.48 4280.68 573.6127 -0.008185801 4195.621 4222.517 4.849003   4.849003   4280.71 1          9  9         1 00:00:00.000 4106.97 -405.8673 10    
    BTCUSDT 2017.09.04 00:00:00.000 4505    4527.49 3972.51 4100.11 1394.645 -0.09069921  4418.239 4360.98  -0.5209265 -0.5209265 4106.97 -1         19 19        1 00:00:00.000 4619.77 -1248.609 2     
    BTCUSDT 2017.09.06 00:00:00.000 4366.49 4662.87 4335.26 4619.77 807.3637 0.05801025   4442.504 4380.527 4.78164    4.78164    4619.77 1          21 21        1 00:00:00.000 4282.8  -729.4086 2     
    BTCUSDT 2017.09.08 00:00:00.000 4691.66 4735.39 4028.93 4282.8  1132.255 -0.0871364   4450.362 4394.624 -4.376081  -4.376081  4282.8  -1         23 23        1 00:00:00.000 3928    828.43    17    




## 04. Calculate the metrics of all the trades


```q
/ EMA calculation

EMA_perfStats: select 
    trade_count: count i,                         / 交易次数
    avg_bps: avg bps,                             / 单笔平均收益 (bps)
    win_ratio: (count i where bps>0) % count i,   / 胜率
    rtn_sum_pct: (sum bps) % 100,                 / 累计收益率 (%) - 近似值
    rtn_prd_pct: 100 * -1 + prd 1 + bps % 10000,  / 累计复利收益率 (%) - 精确值
    max_win_pct: (max bps) % 100,                 / 最大单笔盈利 (%)
    max_loss_pct: (min bps) % 100,                / 最大单笔亏损 (%)
    avg_holds: avg nholds                         / 平均持仓周期 (K线根数)
    by signalside, sym from EMA_result;
```


```q
EMA_perfStats
```




    signalside sym    | trade_count avg_bps  win_ratio rtn_sum_pct rtn_prd_pct max_win_pct max_loss_pct avg_holds
    ------------------| -----------------------------------------------------------------------------------------
    -1         BTCUSDT| 46          92.2381  0.326087  41.50714    5.118351    41.43201    -14.4323     32.53333 
    -1         ETHUSDT| 47          16.05546 0.2553191 7.385513    -47.61401   63.4817     -29.22103    32.86957 
    1          BTCUSDT| 45          1875.959 0.3555556 844.1816    5052.386    367.7643    -23.34403    35.95556 
    1          ETHUSDT| 46          1405.369 0.3913043 646.4699    3163.431    267.0461    -20.1732     34.08696 





```q
/ MACD calculation

MACD_perfStats: select 
    trade_count: count i,                         / 交易次数
    avg_bps: avg bps,                             / 单笔平均收益 (bps)
    win_ratio: (count i where bps>0) % count i,   / 胜率
    rtn_sum_pct: (sum bps) % 100,                 / 累计收益率 (%) - 近似值
    rtn_prd_pct: 100 * -1 + prd 1 + bps % 10000,  / 累计复利收益率 (%) - 精确值
    max_win_pct: (max bps) % 100,                 / 最大单笔盈利 (%)
    max_loss_pct: (min bps) % 100,                / 最大单笔亏损 (%)
    avg_holds: avg nholds                         / 平均持仓周期 (K线根数)
    by signalside, sym from MACD_result;
```


```q
MACD_perfStats
```




    signalside sym    | trade_count avg_bps   win_ratio rtn_sum_pct rtn_prd_pct max_win_pct max_loss_pct avg_holds
    ------------------| ------------------------------------------------------------------------------------------
    -1         BTCUSDT| 112         -32.04037 0.3839286 -35.88522   -62.65075   37.53279    -24.40921    13.44643 
    -1         ETHUSDT| 118         -88.05492 0.3644068 -103.9048   -90.66801   46.13379    -49.70323    12.61017 
    1          BTCUSDT| 112         414.1935  0.3839286 459.7548    2187.584    114.5898    -18.19423    14.3964  
    1          ETHUSDT| 118         376.1195  0.3559322 440.0599    896.811     79.21909    -29.77452    13.80342 




## Find the best paramater combination of EMA

I define the best parameter as the parameter combination that can achive the best avg_bps in different time range. As for the cryptocurrency, I define the time range as 6 months, constitude 5 month as training phase and 1 month as test phase. The total steps are followed:

* define the parameter space
* run every parameter combination(for the first phase, to avoid null, we set up warm-up time range)
* calculate the average of differnt test phase, to decrease the influence of attention of target min phase,we set the limitation of trade number.


```q
/ 构建 EMA 参数空间
nFastList: 5 + 5 * til 8;    / 5 10 15 20 25 30 35 40
nSlowList: 10 + 10 * til 10; / 10 20 30 40 50 60 70 80 90 100

/ 笛卡尔积组合
paramGrid: nFastList cross nSlowList;

/ 过滤 nFast < nSlow，并转化为具有命名列的 table 方便后续遍历
emaParams: flip `nFast`nSlow ! flip paramGrid where paramGrid[;0] < paramGrid[;1];
show "Generated ", string[count emaParams], " valid EMA parameter combinations.";
```

    "Generated 64 valid EMA parameter combinations."



```q
/ 定义单个参数组合的运行函数
runEmaParam: {[param; data]
    f: param[`nFast];
    s: param[`nSlow];
    
    / 1. 计算快慢线和原始信号
    temp: update emaFast: EMA[close; f], emaSlow: EMA[close; s] by sym from data;
    temp: update signal: emaFast - emaSlow from temp;
    
    / 2. 60天预热期保护：将每个 sym 前 60 条记录的 signal 置为空 (0Nf)
    / 利用 KDB+ 的 i (行号) 来定位，确保前 60 天不发出任何交叉信号
    temp: update signal: ?[i < (first i) + 60; 0Nf; signal] by sym from temp;
    
    / 3. 调用之前写好的回测基准函数，计算交易记录
    res: EMA_cross_signal_bench[temp];
    
    / 4. 为交易记录打上当前参数的标签
    res: update nFast: f, nSlow: s from res;
    
    :res;
 };

```


```q
/ 遍历所有参数组合，并将结果 raze 压平为一张全量交易大表
emaAllTrades: raze runEmaParam[; dailyData] each emaParams;
```


```q
5#emaAllTrades
```




    sym     date       time         open     high     low     close    volume   rtn         emaFast  emaSlow  signal    pxenter  signalside j   signalidx n signaltime   pxexit   bps       nholds nFast nSlow
    ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
    BTCUSDT 2017.08.17 00:00:00.000 4261.48  4485.39  4200.74 4285.08  795.1504             4285.08  4285.08            4285.08  -1         1   1         1 00:00:00.000 5760     -3441.989 60     5     10   
    BTCUSDT 2017.10.16 00:00:00.000 5710     5788.91  5585.19 5760.02  1528.996 0.008761837 5592.454 5283.567 308.8871  5760     1          61  61        1 00:00:00.000 6245.05  842.1007  26     5     10   
    BTCUSDT 2017.11.11 00:00:00.000 6503     6797.98  6100    6245.05  2754.157 -0.0402537  6690.327 6752.264 -61.93686 6245.05  -1         87  87        1 00:00:00.000 7240.14  -1593.406 4      5     10   
    BTCUSDT 2017.11.15 00:00:00.000 6575.99  7298     6575.99 7240.06  1779.606 0.1011515   6727.862 6686.008 41.85343  7240.14  1          91  91        1 00:00:00.000 13326.61 8406.564  37     5     10   
    BTCUSDT 2017.12.22 00:00:00.000 15514.03 15699.34 10961   13326.61 36076.27 -0.1398103  15628.91 16090.35 -461.4425 13326.61 -1         128 128       1 00:00:00.000 15059.56 -1300.368 13     5     10   





```q
/ 生成滚动窗口配置表 (Train: 5个月, Test: 1个月)

/获取数据的首尾月份 (KDB+ 中将 date 转换为 month 类型)
startMonth: `month$exec min date from dailyData;
endMonth: `month$exec max date from dailyData;
```


```q
/ 生成一个连续的月份序列
allMonths: startMonth + til 1 + endMonth - startMonth;
totalMonths: count allMonths;
```


```q
totalMonths
```




    103





```q
/ 计算可以生成的完整滚动窗口数量
/ 一个完整的窗口需要 6 个月 (5 Train + 1 Test)
nWindows: 1 + totalMonths - 6;
```


```q
/ 向量化构建窗口配置表
rollWindows: update 
    WindowID: 1 + i,
    Train_Start: `date$allMonths[i],
    Train_End: -1 + `date$allMonths[i + 5],  / 往后推 5 个月的第一天的前一天 (即第 5 个月末)
    Test_Start: `date$allMonths[i + 5],      / 第 6 个月的第一天
    Test_End: -1 + `date$allMonths[i + 6]    / 第 6 个月末
    from ([] i: til nWindows);
```


```q
/  清理不完整的窗口（剔除末尾 Test_End 为空的窗口）
validWindows: select from rollWindows where not null Test_End;
```


```q
/ 获取所有的 (sym, nFast, nSlow) 组合作为基础底座
/ 变量名改为 bKeys 避免与 KDB+ 内置函数 keys 冲突
bKeys: distinct select sym, nFast, nSlow from emaAllTrades;

/ 定义单个窗口的处理函数
calcWindowStats: {[win; trades; bKeys]
    wID: win[`WindowID];
    
    / 提取当前窗口的时间边界
    tTrainStart: win[`Train_Start]; tTrainEnd: win[`Train_End];
    tTestStart:  win[`Test_Start];  tTestEnd:  win[`Test_End];
    
    / 计算 Train 区间的表现 (使用 date 进行判断)
    trainTrades: select from trades where date >= tTrainStart, date <= tTrainEnd;
    trainStats: select train_count: count i, train_bps: avg bps by sym, nFast, nSlow from trainTrades;
    
    / 计算 Test 区间的表现 (使用 date 进行判断)
    testTrades: select from trades where date >= tTestStart, date <= tTestEnd;
    testStats: select test_count: count i, test_bps: avg bps by sym, nFast, nSlow from testTrades;
    
    / 将结果拼接到全量参数底座上 (分步进行 lj)
    res: bKeys lj trainStats;
    res: res lj testStats;
    
    / 处理空值：交易次数空值填 0；收益空值保持 0Nf
    res: update 0^train_count, 0^test_count, WindowID: wID from res;
    
    : res;
 };
```


```q
/ 遍历所有有效窗口，计算指标并压平为一张大表
windowEmaStats: raze calcWindowStats[; emaAllTrades; bKeys] each validWindows;
```


```q
5#select from windowEmaStats where test_count > 0;
```


```q
/ 设定最小交易次数阈值 
/ 97 个月的测试期，我们设定至少需要发生 20 次真实的样本外交易 (大约平均每 4-5 个月 1 次)
minTestTrades: 20;
```


```q
/ 核心聚合逻辑：按币种和参数组合进行全样本统计
globalEmaStats: select 
    total_train_trades: sum train_count,
    avg_train_bps: avg train_bps,
    total_test_trades: sum test_count,
    avg_test_bps: avg test_bps,
    / 计算 Train 和 Test 的收益差异 (Out-of-Sample Degradation)
    / 差值越小(甚至为正)，说明参数越健壮，没有过拟合
    bps_diff: (avg test_bps) - (avg train_bps)
    by sym, nFast, nSlow 
    from windowEmaStats;
```


```q
/ 筛选并排序
/ 过滤掉交易次数太少的偶然参数，然后按 Test 期真实收益降序排列
bestEmaParams: `avg_test_bps xdesc select from globalEmaStats where total_test_trades >= minTestTrades;
```


```q
5#select from bestEmaParams where sym=`BTCUSDT
```




    sym     nFast nSlow| total_train_trades avg_train_bps total_test_trades avg_test_bps bps_diff 
    -------------------| -------------------------------------------------------------------------
    BTCUSDT 20    70   | 163                3532.885      33                3175.137     -357.7484
    BTCUSDT 30    60   | 153                3525.836      31                2873.619     -652.2169
    BTCUSDT 20    80   | 145                2921.833      29                2667.859     -253.9736
    BTCUSDT 25    70   | 145                3216.527      29                2665.991     -550.5353
    BTCUSDT 40    70   | 117                2972.311      23                2628.955     -343.3559





```q
5#select from bestEmaParams where sym=`ETHUSDT
```




    sym     nFast nSlow| total_train_trades avg_train_bps total_test_trades avg_test_bps bps_diff
    -------------------| ------------------------------------------------------------------------
    ETHUSDT 20    70   | 174                5462.593      33                5618.338     155.7448
    ETHUSDT 15    80   | 174                5440.663      33                5439.139     -1.52395
    ETHUSDT 40    100  | 113                5161.336      21                5239.075     77.73913
    ETHUSDT 15    90   | 180                4678.811      35                5239.071     560.2598
    ETHUSDT 10    90   | 194                5107.867      37                5170.974     63.10695




## Find the best parameter of MACD

The working flow is as same as the EMA processing.


```q
/ 定义各自的参数范围
t1: ([] nFast: 5 + 5 * til 8);    / 5 10 15 20 25 30 35 40
t2: ([] nSlow: 10 + 10 * til 10); / 10 20 30 40 50 60 70 80 90 100
t3: ([] nSig: 5 + 5 * til 4);     / 5 10 15 20
```


```q
macdParams: select from (t1 cross t2 cross t3) where nFast < nSlow;
```


```q
/ 定义单个参数组合的运行函数
runMacdParam: {[param; data]
    f: param[`nFast];
    s: param[`nSlow];
    sigPeriod: param[`nSig];
    
    / 1. 直接计算 MACD 直方图 (Diff - Sig) 作为 signal
    / 调用你之前定义的 MACD 函数
    temp: update signal: MACD[close; f; s; sigPeriod] by sym from data;
    
    / 2. 60天预热期保护：将每个 sym 前 60 条记录的 signal 置为空 (0Nf)
    temp: update signal: ?[i < (first i) + 60; 0Nf; signal] by sym from temp;
    
    / 3. 调用 MACD 的回测基准函数，计算交易记录
    res: MACD_cross_signal_bench[temp];
    
    / 4. 为交易记录打上当前参数的标签 (增加 nSig)
    res: update nFast: f, nSlow: s, nSig: sigPeriod from res;
    
    :res;
 };
```


```q
macdAllTrades: raze runMacdParam[; dailyData] each macdParams;
```


```q
5#macdAllTrades
```




    sym     date       time         open    high    low     close   volume   rtn         signal    pxenter signalside j  signalidx n signaltime   pxexit  bps       nholds nFast nSlow nSig
    ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
    BTCUSDT 2017.08.17 00:00:00.000 4261.48 4485.39 4200.74 4285.08 795.1504                       4285.08 -1         1  1         1 00:00:00.000 5760    -3441.989 60     5     10    5   
    BTCUSDT 2017.10.16 00:00:00.000 5710    5788.91 5585.19 5760.02 1528.996 0.008761837 19.20158  5760    1          61 61        1 00:00:00.000 5595    -286.4583 1      5     10    5   
    BTCUSDT 2017.10.17 00:00:00.000 5760    5774.98 5508.63 5595    1429.869 -0.02864921 -24.38266 5595    -1         62 62        1 00:00:00.000 6133.01 -961.5907 12     5     10    5   
    BTCUSDT 2017.10.29 00:00:00.000 5709.98 6189.88 5648.01 6169.98 1804.778 0.07873572  15.78784  6133.01 1          74 74        1 00:00:00.000 6981.72 1383.839  8      5     10    5   
    BTCUSDT 2017.11.06 00:00:00.000 7345.1  7401    6906    6960.12 1763.019 -0.05240156 -22.24342 6981.72 -1         82 82        1 00:00:00.000 7240.14 -370.138  9      5     10    5   





```q
/ 第三部分：将 MACD 全量交易记录映射到滚动窗口并打分
/ 直接复用 EMA 阶段已生成的 validWindows

/ 获取所有的 (sym, nFast, nSlow, nSig) 组合作为基础底座
/ 包含 nSig 维度，确保 256 组参数在每个窗口都有占位
bKeysMacd: distinct select sym, nFast, nSlow, nSig from macdAllTrades;
```


```q
/ 定义单个窗口的处理函数
calcWindowStatsMacd: {[win; trades; bKeys]
    wID: win[`WindowID];
    
    / 提取当前窗口的时间边界 (类型为 date)
    tTrainStart: win[`Train_Start]; tTrainEnd: win[`Train_End];
    tTestStart:  win[`Test_Start];  tTestEnd:  win[`Test_End];
    
    / 计算 Train 区间的表现
    trainTrades: select from trades where date >= tTrainStart, date <= tTrainEnd;
    trainStats: select train_count: count i, train_bps: avg bps by sym, nFast, nSlow, nSig from trainTrades;
    
    / 计算 Test 区间的表现
    testTrades: select from trades where date >= tTestStart, date <= tTestEnd;
    testStats: select test_count: count i, test_bps: avg bps by sym, nFast, nSlow, nSig from testTrades;
    
    / 拼接到底座上 (加入 nSig 进行连接)
    res: bKeys lj trainStats;
    res: res lj testStats;
    
    / 处理空值：交易次数空值填 0；收益空值保持 0Nf
    res: update 0^train_count, 0^test_count, WindowID: wID from res;
    
    : res;
 };
```


```q
/ 遍历所有有效窗口，计算指标并压平为一张大表
windowMacdStats: raze calcWindowStatsMacd[; macdAllTrades; bKeysMacd] each validWindows;
```


```q
minTestTradesMacd: 20;
```


```q
globalMacdStats: select 
    total_train_trades: sum train_count,
    avg_train_bps: avg train_bps,
    total_test_trades: sum test_count,
    avg_test_bps: avg test_bps,
    / 计算 Train 和 Test 的收益差异 (Out-of-Sample Degradation)
    bps_diff: (avg test_bps) - (avg train_bps)
    by sym, nFast, nSlow, nSig 
    from windowMacdStats;
```


```q
bestMacdParams: `avg_test_bps xdesc select from globalMacdStats where total_test_trades >= minTestTradesMacd;
```


```q
5#select from bestMacdParams where sym=`BTCUSDT
```




    sym     nFast nSlow nSig| total_train_trades avg_train_bps total_test_trades avg_test_bps bps_diff 
    ------------------------| -------------------------------------------------------------------------
    BTCUSDT 40    100   20  | 296                1424.27       60                1179.091     -245.179 
    BTCUSDT 35    100   20  | 316                1366.156      64                1037.113     -329.0425
    BTCUSDT 40    90    20  | 316                1326.291      64                1028.602     -297.6892
    BTCUSDT 40    100   15  | 346                1282.361      70                1013.686     -268.6752
    BTCUSDT 35    100   15  | 346                1233.301      70                966.1835     -267.1171





```q
5#select from bestMacdParams where sym=`ETHUSDT
```




    sym     nFast nSlow nSig| total_train_trades avg_train_bps total_test_trades avg_test_bps bps_diff 
    ------------------------| -------------------------------------------------------------------------
    ETHUSDT 25    100   15  | 445                1628.656      87                1723         94.34433 
    ETHUSDT 25    90    15  | 425                1660.741      83                1703.626     42.88572 
    ETHUSDT 20    90    20  | 407                1850.147      81                1686.922     -163.2248
    ETHUSDT 25    80    15  | 425                1690.729      83                1645.809     -44.92006
    ETHUSDT 30    70    15  | 385                1765.895      77                1638.286     -127.6093





```q

```


```q

```

# Analyze Hourly Data


```q
hourlyPath: `$"E:/Learning_journal_at_CUHK/FTEC5530_Quantitative and Algorithmic Trading/Computational Project/crypto_hourly.csv";

hourlyData: ("SDTFFFFF"; enlist ",") 0: hourlyPath;

hourlyData: `sym`date`time xasc hourlyData;

hourlyData: update rtn: -1 + close % prev close by sym from hourlyData;

5 # hourlyData
```




    sym     date       time         open     high     low      close    volume   rtn         
    -----------------------------------------------------------------------------------------
    BTCUSDT 2021.01.01 00:00:00.000 28923.63 29031.34 28690.17 28995.13 2311.811             
    BTCUSDT 2021.01.01 01:00:00.000 28995.13 29470    28960.35 29409.99 5403.068 0.01430792  
    BTCUSDT 2021.01.01 02:00:00.000 29410    29465.26 29120.03 29194.65 2384.232 -0.007322002
    BTCUSDT 2021.01.01 03:00:00.000 29195.25 29367    29150.02 29278.4  1461.345 0.002868676 
    BTCUSDT 2021.01.01 04:00:00.000 29278.41 29395    29029.4  29220.31 2038.047 -0.001984057





```q
/ 1. 在 hourlyData 上计算一次基准的 EMA 和 MACD (使用经典参数 12, 26, 9 仅作格式测试)
testDataHourly: update 
    emaFast: EMA[close; 12], 
    emaSlow: EMA[close; 26], 
    macd_hist: MACD[close; 12; 26; 9] 
    by sym from hourlyData;

/ 2. 生成 EMA 小时级别回测结果
EMA_result_hourly: EMA_cross_signal_bench[update signal:emaFast - emaSlow from testDataHourly];

/ 3. 生成 MACD 小时级别回测结果
MACD_result_hourly: MACD_cross_signal_bench[update signal:macd_hist from testDataHourly];
```


```q
5#EMA_result_hourly
```




    sym     date       time         open     high     low      close    volume   rtn         emaFast  emaSlow  macd_hist  signal    pxenter  signalside j    signalidx n signaltime   pxexit   bps       nholds
    -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
    BTCUSDT 2021.01.01 00:00:00.000 28923.63 29031.34 28690.17 28995.13 2311.811             28995.13 28995.13 0          0         28995.13 -1         1    1         1 00:00:00.000 32474.34 -1199.929 600   
    BTCUSDT 2021.01.26 00:00:00.000 32254.19 32793.01 31758    32474.33 3799.041 0.006824848 33073.68 33113.45 -225.5561  -39.77372 32474.34 -1         601  601       1 00:00:00.000 56880    -7515.368 1246  
    BTCUSDT 2021.03.19 00:00:00.000 57641    57689.65 56270.74 56880    4455.452 -0.01332497 57844.18 57865.61 -232.6633  -21.42707 56880    -1         1847 1847      1 00:00:00.000 58331.42 -255.1723 48    
    BTCUSDT 2021.03.21 00:00:00.000 58100.02 58589.1  57811.41 58331.43 2342.93  0.003943907 58679.91 58692.52 -113.6654  -12.61103 58331.42 -1         1895 1895      1 00:00:00.000 60452.35 -363.5999 552   
    BTCUSDT 2021.04.13 00:00:00.000 59860.01 60473    59805.15 60452.35 2540.405 0.00989559  60083.83 60052.49 -0.8275276 31.33772  60452.35 1          2447 2447      1 00:00:00.000 58858.6  -263.6374 643   





```q
5#MACD_result_hourly
```




    sym     date       time         open     high     low      close    volume   rtn          emaFast  emaSlow  macd_hist signal    pxenter  signalside j    signalidx n signaltime   pxexit   bps       nholds
    -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
    BTCUSDT 2021.01.01 00:00:00.000 28923.63 29031.34 28690.17 28995.13 2311.811              28995.13 28995.13 0         0         28995.13 -1         1    1         1 00:00:00.000 38793.24 -3379.226 168   
    BTCUSDT 2021.01.08 00:00:00.000 39432.48 39699.87 38793.23 38793.23 3387.175 -0.01620627  38930.07 38054.45 -63.78425 -63.78425 38793.24 -1         169  169       1 00:00:00.000 37159.51 421.1378  192   
    BTCUSDT 2021.01.16 00:00:00.000 36737.43 37428.05 36724.17 37159.51 4169.147 0.01135723   36627.55 37113.47 31.07765  31.07765  37159.51 1          361  361       1 00:00:00.000 32575.15 -1233.698 216   
    BTCUSDT 2021.01.25 00:00:00.000 32259.45 32831.07 32175.61 32574.71 4492.345 0.009758555  32108.63 32172.13 36.35275  36.35275  32575.15 1          577  577       1 00:00:00.000 47669.03 4633.557  527   
    BTCUSDT 2021.02.16 00:00:00.000 47911.1  47958.4  47003.62 47669.02 4446.883 -0.005052691 48087.98 48049.16 -8.985436 -8.985436 47669.03 -1         1104 1104      1 00:00:00.000 50507.24 -595.3992 216   





```q
/ 1. 获取 Hourly 数据的首尾月份
startMonthH: `month$exec min date from hourlyData;
endMonthH: `month$exec max date from hourlyData;

/ 2. 生成连续月份序列与切片
allMonthsH: startMonthH + til 1 + endMonthH - startMonthH;
nWindowsH: 1 + count[allMonthsH] - 6;

rollWindowsH: update 
    WindowID: 1 + i,
    Train_Start: `date$allMonthsH[i],
    Train_End: -1 + `date$allMonthsH[i + 5],
    Test_Start: `date$allMonthsH[i + 5],
    Test_End: -1 + `date$allMonthsH[i + 6]
    from ([] i: til nWindowsH);

validWindowsH: select from rollWindowsH where not null Test_End;
```


```q
5#validWindowsH
```




    i WindowID Train_Start Train_End  Test_Start Test_End  
    -------------------------------------------------------
    0 1        2021.01.01  2021.05.31 2021.06.01 2021.06.30
    1 2        2021.02.01  2021.06.30 2021.07.01 2021.07.31
    2 3        2021.03.01  2021.07.31 2021.08.01 2021.08.31
    3 4        2021.04.01  2021.08.31 2021.09.01 2021.09.30
    4 5        2021.05.01  2021.09.30 2021.10.01 2021.10.31





```q
/ 1. 放大参数空间以适应小时线 (快线: 12~96h, 慢线: 24~240h)
nFastListH: 12 + 12 * til 8;    
nSlowListH: 24 + 24 * til 10;   

/ 【修改点】拆分成两步：先生成网格，再进行右侧引用过滤
paramGridH: nFastListH cross nSlowListH;
emaParamsH: flip `nFast`nSlow ! flip paramGridH where paramGridH[;0] < paramGridH[;1];

/ 2. 定义适应小时线的运行函数 (预热期改为 1440)
runEmaParamHourly: {[param; data]
    f: param[`nFast]; s: param[`nSlow];
    temp: update signal: (EMA[close; f] - EMA[close; s]) by sym from data;
    / 注意这里：1440 代表 60天的预热期
    temp: update signal: ?[i < (first i) + 1440; 0Nf; signal] by sym from temp;
    res: EMA_cross_signal_bench[temp];
    : update nFast: f, nSlow: s from res;
 };

/ 3. 计算全量大表与打分
emaAllTradesH: raze runEmaParamHourly[; hourlyData] each emaParamsH;
bKeysEmaH: distinct select sym, nFast, nSlow from emaAllTradesH;

/ 直接复用你之前定义的 calcWindowStats 函数
windowEmaStatsH: raze calcWindowStats[; emaAllTradesH; bKeysEmaH] each validWindowsH;
```


```q
/ ========================================================================
/ 【补充】4. 小时线 EMA 全局聚合评估与最佳参数提取
/ ========================================================================
/ 设定最小测试期交易次数限制（为了剔除偶然性，要求至少发生50次交易）
minTestTradesEmaH: 50; 

globalEmaStatsH: select 
    total_train_trades: sum train_count,
    avg_train_bps: avg train_bps,
    total_test_trades: sum test_count,
    avg_test_bps: avg test_bps,
    bps_diff: (avg test_bps) - (avg train_bps)
    by sym, nFast, nSlow 
    from windowEmaStatsH;

/ 根据测试期平均单笔盈亏(avg_test_bps)降序排列，得出最佳参数
bestEmaParamsH: `avg_test_bps xdesc select from globalEmaStatsH where total_test_trades >= minTestTradesEmaH;

```


```q
5 # select from bestEmaParamsH where sym=`BTCUSDT
```




    sym     nFast nSlow| total_train_trades avg_train_bps total_test_trades avg_test_bps bps_diff
    -------------------| ------------------------------------------------------------------------
    BTCUSDT 96    216  | 824                634.7648      170               1180.4       545.6348
    BTCUSDT 60    168  | 1322               458.8426      272               1104.311     645.4687
    BTCUSDT 60    240  | 956                1047.351      194               1072.218     24.86659
    BTCUSDT 36    216  | 1388               677.9247      288               929.6845     251.7598
    BTCUSDT 96    120  | 1278               158.2543      262               929.4726     771.2183





```q
5 # select from bestEmaParamsH where sym=`ETHUSDT
```




    sym     nFast nSlow| total_train_trades avg_train_bps total_test_trades avg_test_bps bps_diff
    -------------------| ------------------------------------------------------------------------
    ETHUSDT 96    216  | 781                447.3175      160               931.8144     484.4969
    ETHUSDT 96    240  | 749                587.6606      152               913.0971     325.4365
    ETHUSDT 84    216  | 855                508.9826      172               757.2544     248.2718
    ETHUSDT 72    216  | 927                137.9767      188               675.4695     537.4927
    ETHUSDT 84    240  | 771                442.8103      158               661.8588     219.0485





```q
/ 1. 生成适应小时线的 MACD 参数空间 (快/慢线同上，信号线取 6~24h)
t1H: ([] nFast: 12 + 12 * til 8);
t2H: ([] nSlow: 24 + 24 * til 10);
t3H: ([] nSig: 6 + 6 * til 4);
macdParamsH: select from (t1H cross t2H cross t3H) where nFast < nSlow;

/ 2. 定义 MACD 小时线运行函数
runMacdParamHourly: {[param; data]
    f: param[`nFast]; s: param[`nSlow]; sigPeriod: param[`nSig];
    temp: update signal: MACD[close; f; s; sigPeriod] by sym from data;
    / 预热期 1440 小时
    temp: update signal: ?[i < (first i) + 1440; 0Nf; signal] by sym from temp;
    res: MACD_cross_signal_bench[temp];
    : update nFast: f, nSlow: s, nSig: sigPeriod from res;
 };

/ 3. 压平全量交易大表 (计算耗时可能会略长)
macdAllTradesH: raze runMacdParamHourly[; hourlyData] each macdParamsH;

/ 4. 切片打分 (直接复用之前定义的 calcWindowStatsMacd 函数)
bKeysMacdH: distinct select sym, nFast, nSlow, nSig from macdAllTradesH;
windowMacdStatsH: raze calcWindowStatsMacd[; macdAllTradesH; bKeysMacdH] each validWindowsH;

/ 5. 全局聚合评估
/ 由于小时线交易极其频繁，为了保证稳健性，我们将最小交易次数阈值提升至 50 次
minTestTradesH: 50; 

globalMacdStatsH: select 
    total_train_trades: sum train_count,
    avg_train_bps: avg train_bps,
    total_test_trades: sum test_count,
    avg_test_bps: avg test_bps,
    bps_diff: (avg test_bps) - (avg train_bps)
    by sym, nFast, nSlow, nSig 
    from windowMacdStatsH;

bestMacdParamsH: `avg_test_bps xdesc select from globalMacdStatsH where total_test_trades >= minTestTradesH;
```


```q
5#select from bestMacdParamsH where sym=`BTCUSDT
```




    sym     nFast nSlow nSig| total_train_trades avg_train_bps total_test_trades avg_test_bps bps_diff 
    ------------------------| -------------------------------------------------------------------------
    BTCUSDT 96    216   12  | 4366               102.7824      885               133.9652     31.18286 
    BTCUSDT 36    192   24  | 4608               123.1785      915               131.5563     8.377759 
    BTCUSDT 84    96    24  | 3985               112.4986      799               118.8757     6.377108 
    BTCUSDT 48    120   18  | 4915               124.1521      977               118.7614     -5.390665
    BTCUSDT 84    120   6   | 6511               63.16187      1307              116.7336     53.57171 





```q
5#select from bestMacdParamsH where sym=`ETHUSDT
```




    sym     nFast nSlow nSig| total_train_trades avg_train_bps total_test_trades avg_test_bps bps_diff
    ------------------------| ------------------------------------------------------------------------
    ETHUSDT 36    192   24  | 4654               184.5161      933               194.9632     10.44712
    ETHUSDT 84    144   18  | 4011               160.6624      803               185.9742     25.3118 
    ETHUSDT 96    120   24  | 3523               128.2207      713               166.6246     38.40389
    ETHUSDT 84    168   18  | 3859               135.2389      785               165.3697     30.13083
    ETHUSDT 96    120   18  | 3967               122.3351      793               154.4153     32.0802 





```q

```
