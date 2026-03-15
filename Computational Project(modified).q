dailyPath: `$"E:/Learning_journal_at_CUHK/FTEC5530_Quantitative and Algorithmic Trading/Computational Project/crypto_daily.csv";

dailyData: ("SDTFFFFF"; enlist ",") 0: dailyPath;

/ asc the data
dailyData: `sym`date`time xasc dailyData;

/ calculate the rtn by the close price
dailyData: update rtn: -1 + close % prev close by sym from dailyData;

\c 500 500
5#dailyData

/ statictic the data
select count_i: count i, start_date: min date, end_date: max date by sym from dailyData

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

/calculate
testData: update 
    emaFast: EMA[close; 12], 
    emaSlow: EMA[close; 26], 
    macd_hist: MACD[close; 12; 26; 9] 
    by sym from dailyData

5#testData

-5#testData

/ EMA
/ m supposed to be the EMA FAST minuse EMA SLOW
EMA_signal:{[m]
    m: update signalside:?[signal>0;1i;-1i], j:sums 1^i - prev i by sym from m;
    m: update signalidx:fills ?[0= deltas signalside;0N;j] by sym from m;
    update n:sums abs signalside, signaltime:first time by sym,signalidx from m
 };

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

/ call for EMA
5#update signal:emaFast - emaSlow from testData

EMA_result: EMA_cross_signal_bench[update signal:emaFast - emaSlow from testData];

5#EMA_result

/ call for MACD
5#update signal:macd_hist from testData

MACD_result: MACD_cross_signal_bench[update signal:macd_hist from testData];

5# MACD_result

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

EMA_perfStats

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

MACD_perfStats

/ 构建 EMA 参数空间
nFastList: 5 + 5 * til 8;    / 5 10 15 20 25 30 35 40
nSlowList: 10 + 10 * til 10; / 10 20 30 40 50 60 70 80 90 100

/ 笛卡尔积组合
paramGrid: nFastList cross nSlowList;

/ 过滤 nFast < nSlow，并转化为具有命名列的 table 方便后续遍历
emaParams: flip `nFast`nSlow ! flip paramGrid where paramGrid[;0] < paramGrid[;1];
show "Generated ", string[count emaParams], " valid EMA parameter combinations.";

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


/ 遍历所有参数组合，并将结果 raze 压平为一张全量交易大表
emaAllTrades: raze runEmaParam[; dailyData] each emaParams;

5#emaAllTrades

/ 生成滚动窗口配置表 (Train: 5个月, Test: 1个月)

/获取数据的首尾月份 (KDB+ 中将 date 转换为 month 类型)
startMonth: `month$exec min date from dailyData;
endMonth: `month$exec max date from dailyData;

/ 生成一个连续的月份序列
allMonths: startMonth + til 1 + endMonth - startMonth;
totalMonths: count allMonths;

totalMonths

/ 计算可以生成的完整滚动窗口数量
/ 一个完整的窗口需要 6 个月 (5 Train + 1 Test)
nWindows: 1 + totalMonths - 6;

/ 向量化构建窗口配置表
rollWindows: update 
    WindowID: 1 + i,
    Train_Start: `date$allMonths[i],
    Train_End: -1 + `date$allMonths[i + 5],  / 往后推 5 个月的第一天的前一天 (即第 5 个月末)
    Test_Start: `date$allMonths[i + 5],      / 第 6 个月的第一天
    Test_End: -1 + `date$allMonths[i + 6]    / 第 6 个月末
    from ([] i: til nWindows);

/  清理不完整的窗口（剔除末尾 Test_End 为空的窗口）
validWindows: select from rollWindows where not null Test_End;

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

/ 遍历所有有效窗口，计算指标并压平为一张大表
windowEmaStats: raze calcWindowStats[; emaAllTrades; bKeys] each validWindows;

5#select from windowEmaStats where test_count > 0;

/ 设定最小交易次数阈值 
/ 97 个月的测试期，我们设定至少需要发生 20 次真实的样本外交易 (大约平均每 4-5 个月 1 次)
minTestTrades: 20;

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

/ 筛选并排序
/ 过滤掉交易次数太少的偶然参数，然后按 Test 期真实收益降序排列
bestEmaParams: `avg_test_bps xdesc select from globalEmaStats where total_test_trades >= minTestTrades;

5#select from bestEmaParams where sym=`BTCUSDT

5#select from bestEmaParams where sym=`ETHUSDT

/ 定义各自的参数范围
t1: ([] nFast: 5 + 5 * til 8);    / 5 10 15 20 25 30 35 40
t2: ([] nSlow: 10 + 10 * til 10); / 10 20 30 40 50 60 70 80 90 100
t3: ([] nSig: 5 + 5 * til 4);     / 5 10 15 20

macdParams: select from (t1 cross t2 cross t3) where nFast < nSlow;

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

macdAllTrades: raze runMacdParam[; dailyData] each macdParams;

5#macdAllTrades

/ 第三部分：将 MACD 全量交易记录映射到滚动窗口并打分
/ 直接复用 EMA 阶段已生成的 validWindows

/ 获取所有的 (sym, nFast, nSlow, nSig) 组合作为基础底座
/ 包含 nSig 维度，确保 256 组参数在每个窗口都有占位
bKeysMacd: distinct select sym, nFast, nSlow, nSig from macdAllTrades;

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

/ 遍历所有有效窗口，计算指标并压平为一张大表
windowMacdStats: raze calcWindowStatsMacd[; macdAllTrades; bKeysMacd] each validWindows;

minTestTradesMacd: 20;

globalMacdStats: select 
    total_train_trades: sum train_count,
    avg_train_bps: avg train_bps,
    total_test_trades: sum test_count,
    avg_test_bps: avg test_bps,
    / 计算 Train 和 Test 的收益差异 (Out-of-Sample Degradation)
    bps_diff: (avg test_bps) - (avg train_bps)
    by sym, nFast, nSlow, nSig 
    from windowMacdStats;

bestMacdParams: `avg_test_bps xdesc select from globalMacdStats where total_test_trades >= minTestTradesMacd;

5#select from bestMacdParams where sym=`BTCUSDT

5#select from bestMacdParams where sym=`ETHUSDT





hourlyPath: `$"E:/Learning_journal_at_CUHK/FTEC5530_Quantitative and Algorithmic Trading/Computational Project/crypto_hourly.csv";

hourlyData: ("SDTFFFFF"; enlist ",") 0: hourlyPath;

hourlyData: `sym`date`time xasc hourlyData;

hourlyData: update rtn: -1 + close % prev close by sym from hourlyData;

5 # hourlyData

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

5#EMA_result_hourly

5#MACD_result_hourly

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

5#validWindowsH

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


5 # select from bestEmaParamsH where sym=`BTCUSDT

5 # select from bestEmaParamsH where sym=`ETHUSDT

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

5#select from bestMacdParamsH where sym=`BTCUSDT

5#select from bestMacdParamsH where sym=`ETHUSDT


