(* ============ DL_Algo / FB_DL_MsaGrrStudySeq ============
   功能：GRR 研究采集三层顺控(件→评价人→试验)，相超时与漏采故障
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：计数 [件]/[人]/[次]，超时 [s]
   三层循环口径：内层试验、中层评价人、外层零件；对外件号按镜像降序展示
        nPartIdx = nPartCnt + 1 - 内部升序号，内部一律升序推进，禁用降序循环
   计划样本数按镜像升序累计：FOR nJ := 0 TO nPartCnt-1 累加 人*次
   同拍双窗配比约束：tSampleTimeout 必须小于 tPhaseTimeout，否则漏采码被
        相超时码覆盖，首因错报成末因
   出口语义：bDone 与 bFault 为锁存式，仅复位沿或撤使能清除；bSampleReq 为电平
   红线：R14 零属性封装，出口全走 VAR_OUTPUT；R7 定时器与沿检测无条件刷新；R20 撤使能清零计数器；
        R22 使能门与出口闸置于最后
   枚举归属 Ownership：E_DL_MsaGrrStudyPhase 归属本文件，全库唯一
   ============================================================ *)
TYPE E_DL_MsaGrrStudyPhase :
(
    eMsaIdle  := 0,     // 空闲待启 / idle waiting for start
    eMsaPart  := 10,    // 件层准备 / part layer preparation
    eMsaAppr  := 20,    // 评价人层准备 / appraiser layer preparation
    eMsaTrial := 30,    // 试验层请求采样 / trial layer sample request
    eMsaWait  := 40,    // 采样间等待就绪消失 / wait for ready to fall
    eMsaDone  := 50,    // 完成采满 / all samples collected
    eMsaFault := 60     // 故障相 / fault phase
);
END_TYPE
FUNCTION_BLOCK FB_DL_MsaGrrStudySeq
VAR_INPUT
    bEnable        : BOOL;            // TRUE=允许采集 / enables the study
    bStart         : BOOL;            // 启动沿触发 / rising edge starts the study
    bReset         : BOOL;            // 复位沿清锁存 / rising edge clears latches
    bSampleReady   : BOOL;            // TRUE=本样本已入库 / TRUE when a sample is stored
    nPartCnt       : INT := 10;       // 零件数 [件] / number of parts
    nApprCnt       : INT := 3;        // 评价人数 [人] / number of appraisers
    nTrialCnt      : INT := 3;        // 每人每件试验次数 [次] / trials per appraiser
    tSampleTimeout : TIME := T#3S;    // 单样本等待超时 [s] / sample wait timeout
    tPhaseTimeout  : TIME := T#10S;   // 相驻留超时 [s] / phase dwell timeout
END_VAR
VAR_OUTPUT
    bRunning   : BOOL;                    // TRUE=采集进行中 / TRUE while collecting
    bDone      : BOOL;                    // TRUE=采满锁存 / latched completion
    bFault     : BOOL;                    // TRUE=故障锁存 / latched fault
    bSampleReq : BOOL;                    // TRUE=请求采样电平 / sample request level
    nPartIdx   : INT;                     // 镜像降序件号 [号] / mirrored part index
    nApprIdx   : INT;                     // 当前评价人号 [号] / appraiser index
    nTrialIdx  : INT;                     // 当前试验号 [号] / trial index
    nCollected : INT;                     // 已采集样本数 [个] / collected sample count
    nPlan      : INT;                     // 计划样本总数 [个] / planned sample total
    ePhase     : E_DL_MsaGrrStudyPhase;   // 当前相 / current phase
    uCode      : UDINT;                   // 信息/故障码，0=正常 / status code
END_VAR
VAR
    _ePhase   : E_DL_MsaGrrStudyPhase := eMsaIdle;    // 内部相 / internal phase
    _bFault   : BOOL := FALSE;          // 故障锁存 / fault latch
    _uCode    : UDINT := 16#0000_0000;  // 内部码字 / internal code word
    _bDone    : BOOL := FALSE;          // 完成锁存 / done latch
    _bReq     : BOOL := FALSE;          // 请求采样电平 / request level
    _bEnPhase : BOOL := FALSE;          // 相看门狗使能 / phase watchdog enable
    _bEnSample : BOOL := FALSE;         // 采样看门狗使能 / sample watchdog enable
    _nPart    : INT := 1;               // 内部件号(升序)[号] / internal part index
    _nAppr    : INT := 1;               // 内部评价人号 [号] / internal appraiser index
    _nTrial   : INT := 1;               // 内部试验号 [号] / internal trial index
    _nCollect : INT := 0;               // 已采集数 [个] / collected count
    _nPlan    : INT := 0;               // 计划总数 [个] / planned total
    nJ        : INT;                    // 镜像升序循环索引 [索引] / mirrored ascending index
END_VAR
VAR
    rtStart  : R_TRIG;    // 启动沿检测 / start edge detector
    rtReset  : R_TRIG;    // 复位沿检测 / reset edge detector
    rtSample : R_TRIG;    // 采样就绪沿检测 / sample ready edge detector
    tonPhase : TON;       // 相驻留看门狗 / phase dwell watchdog
    tonSample : TON;      // 单样本等待看门狗 / sample wait watchdog
END_VAR
(* 1 边沿与定时器无条件周期刷新 R7 *)
rtStart(CLK := bStart);          // 启动沿 / start edge
rtReset(CLK := bReset);          // 复位沿 / reset edge
rtSample(CLK := bSampleReady);   // 采样就绪沿 / sample ready edge
_bEnPhase := (_ePhase = eMsaPart) OR (_ePhase = eMsaAppr) OR (_ePhase = eMsaWait);
_bEnSample := (_ePhase = eMsaTrial);    // 采样窗仅试验层使能
tonPhase(IN := _bEnPhase AND NOT _bFault, PT := tPhaseTimeout);     // 相驻留计时
tonSample(IN := _bEnSample AND NOT _bFault, PT := tSampleTimeout);  // 采样等待计时
(* 2 复位沿作用域：清锁存、清三层计数、迁空闲相 R50-2 *)
IF rtReset.Q THEN
    _bFault := FALSE;         // 清故障锁存 / clear fault latch
    _uCode := 16#0000_0000;   // 清码字 / clear code word
    _bDone := FALSE;          // 清完成锁存 / clear done latch
    _bReq := FALSE;           // 撤采样请求 / cancel request
    _nPart := 1;              // 件号回初始 / part index to first
    _nAppr := 1;              // 评价人号回初始 / appraiser index to first
    _nTrial := 1;             // 试验号回初始 / trial index to first
    _nCollect := 0;           // 已采集数清零 / clear collected count
    _ePhase := eMsaIdle;      // 迁空闲相 / back to idle
END_IF
(* 3 组态域闸：三层计数至少为 1，两个超时为正且满足配比约束 *)
IF (nPartCnt < 1) OR (nApprCnt < 1) OR (nTrialCnt < 1)
   OR (tPhaseTimeout <= T#0S) OR (tSampleTimeout <= T#0S)
   OR (tSampleTimeout >= tPhaseTimeout) THEN
    _uCode := 16#0002_1401;    // 组态域越界码 / configuration domain code
    _bFault := TRUE;           // 置故障锁存 / set fault latch
END_IF
(* 4 启动沿：仅空闲且无故障时开始采集 FB51-4 *)
IF rtStart.Q AND bEnable AND (NOT _bFault) AND (_ePhase = eMsaIdle) THEN
    _ePhase := eMsaPart;      // 迁件层 / enter part layer
    _bDone := FALSE;          // 清新循环完成位 / clear done for new run
    _nPart := 1;              // 件号从第一件起 / start from first part
    _nAppr := 1;              // 评价人从第一人起 / start from first appraiser
    _nTrial := 1;             // 试验从第一次起 / start from first trial
    _nCollect := 0;           // 已采集清零 / clear collected count
END_IF
(* 5 三层顺控 R6：ENUM + CASE + ELSE 兜底 *)
CASE _ePhase OF
eMsaIdle:                      // 空闲相：不请求采样
    _bReq := FALSE;            // 撤请求 / no request
eMsaPart:                      // 件层准备：确认当前件就位后转评价人层
    _bReq := FALSE;            // 件层不请求 / no request at part layer
    _ePhase := eMsaAppr;       // 转评价人层 / go to appraiser layer
eMsaAppr:                      // 评价人层准备：确认评价人切换完成后转试验层
    _bReq := FALSE;            // 人层不请求 / no request at appraiser layer
    _ePhase := eMsaTrial;      // 转试验层 / go to trial layer
eMsaTrial:                     // 试验层：请求采样并等待就绪沿
    _bReq := TRUE;             // 置请求电平 / raise request level
    IF rtSample.Q THEN
        _bReq := FALSE;        // 收到样本撤请求 / drop request after sample
        IF _nCollect < 32767 THEN
            _nCollect := _nCollect + 1;    // 采集数自增 / increment collected
        END_IF
        IF _nTrial < nTrialCnt THEN
            _nTrial := _nTrial + 1;        // 同人同件下一次试验 / next trial
            _ePhase := eMsaWait;           // 转等待相 / go to wait phase
        ELSE
            _nTrial := 1;                  // 试验号归位 / reset trial index
            IF _nAppr < nApprCnt THEN
                _nAppr := _nAppr + 1;      // 下一评价人 / next appraiser
                _ePhase := eMsaWait;       // 转等待相 / go to wait phase
            ELSE
                _nAppr := 1;               // 评价人号归位 / reset appraiser index
                IF _nPart < nPartCnt THEN
                    _nPart := _nPart + 1;  // 下一零件 / next part
                    _ePhase := eMsaWait;   // 转等待相 / go to wait phase
                ELSE
                    _bDone := TRUE;        // 三层采满 / all three layers done
                    _ePhase := eMsaDone;   // 转完成相 / go to done phase
                END_IF
            END_IF
        END_IF
    ELSIF NOT bEnable THEN
        _uCode := 16#0002_1421;    // 撤使能信息码 / enable lost info code
        _bReq := FALSE;            // 撤请求 / drop request
        _ePhase := eMsaIdle;       // 回空闲相 / back to idle
    END_IF
eMsaWait:                      // 等待相：就绪沿消失后继续，退出条件两条 R98
    _bReq := FALSE;            // 等待期不请求 / no request while waiting
    IF NOT bSampleReady THEN
        _ePhase := eMsaPart;   // 前置消失后继续下一组 / continue after ready falls
    ELSIF NOT bEnable THEN
        _uCode := 16#0002_1421;    // 撤使能信息码 / enable lost info code
        _ePhase := eMsaIdle;       // 回空闲相 / back to idle
    END_IF
eMsaDone:                      // 完成相：保持完成位，按镜像升序累计计划总数
    _bReq := FALSE;            // 完成不请求 / no request when done
    _nPlan := 0;               // 计划总数清零 / clear planned total
    FOR nJ := 0 TO (nPartCnt - 1) DO
        _nPlan := _nPlan + nApprCnt * nTrialCnt;    // 升序累计计划样本 / accumulate planned
    END_FOR;
eMsaFault:                     // 故障相：安全侧锁定
    _bReq := FALSE;            // 撤采样请求 / cancel request
    _nCollect := 0;            // 已采集清零，防污染下轮 / clear collected count
ELSE                           // 非法相值兜底 R6
    _uCode := 16#0002_14FF;    // 非法相码 / illegal phase code
    _bFault := TRUE;           // 置故障锁存 / set fault latch
    _ePhase := eMsaFault;      // 迁故障相 / go to fault phase
    _bReq := FALSE;            // 撤请求 / drop request
END_CASE;
(* 6 撤使能闸：三层计数与请求全部回安全初值 R20/R22 *)
IF NOT bEnable THEN
    _bReq := FALSE;            // 撤请求 / drop request
    _nCollect := 0;            // 采集数清零 / clear collected count
    _nPlan := 0;               // 计划总数清零 / clear planned total
    _nPart := 1;               // 件号回初始 / part index to first
    _nAppr := 1;               // 评价人号回初始 / appraiser index to first
    _nTrial := 1;              // 试验号回初始 / trial index to first
    _bDone := FALSE;           // 清完成锁存 / clear done latch
    tonPhase.IN := FALSE;      // 撤使能复位移相看门狗输入 / reset phase watchdog input
    tonSample.IN := FALSE;     // 撤使能复位采样看门狗输入 / reset sample watchdog input
    IF (_ePhase <> eMsaIdle) AND (_ePhase <> eMsaFault) THEN
        _ePhase := eMsaIdle;   // 非故障态迁回空闲 / back to idle unless faulted
    END_IF
END_IF
(* 7 两窗超时：漏采码与相超时码独立，归因唯一 R190；两判据均串 bEnable
   防撤使能后看门狗残留计时被判成虚假超时并锁存 *)
IF (tonSample.Q) AND bEnable THEN
    _uCode := 16#0002_1402;    // 样本超时未就绪(漏采)/ sample timeout code
    _bFault := TRUE;           // 置故障锁存 / set fault latch
    _bReq := FALSE;            // 撤请求 / drop request
END_IF
IF (tonPhase.Q) AND bEnable THEN
    IF _ePhase = eMsaPart THEN
        _uCode := 16#0002_1411;    // 件层相超时 / part layer timeout
    ELSIF _ePhase = eMsaAppr THEN
        _uCode := 16#0002_1412;    // 人层相超时 / appraiser layer timeout
    ELSIF _ePhase = eMsaWait THEN
        _uCode := 16#0002_1413;    // 等待相超时 / wait phase timeout
    ELSE
        _uCode := 16#0002_1414;    // 相外超时代码 / out-of-phase timeout
    END_IF
    _bFault := TRUE;           // 置故障锁存 / set fault latch
END_IF
(* 8 故障统一迁相闸：解除段之后执行 FB50-1④ *)
IF _bFault AND (_ePhase <> eMsaFault) THEN
    _ePhase := eMsaFault;      // 迁入故障相 / enter fault phase
    _bReq := FALSE;            // 故障相不请求 / no request in fault
END_IF
(* 9 统一出口：单点裁定，后段不覆盖使能门 R22 *)
bRunning := (_ePhase = eMsaPart) OR (_ePhase = eMsaAppr)
            OR (_ePhase = eMsaTrial) OR (_ePhase = eMsaWait);
bDone := _bDone;               // 完成位取自锁存 / done from latch
bFault := _bFault;             // 故障位取自锁存 / fault from latch
bSampleReq := _bReq;           // 请求电平出口 / request level output
nApprIdx := _nAppr;            // 评价人号出口 / appraiser index output
nTrialIdx := _nTrial;          // 试验号出口 / trial index output
nCollected := _nCollect;       // 采集数出口 / collected count output
nPlan := _nPlan;               // 计划总数出口 / planned total output
ePhase := _ePhase;             // 相出口 / phase output
uCode := _uCode;               // 码字出口 / code output
nPartIdx := nPartCnt + 1 - _nPart;    // 镜像降序件号 / mirrored descending part index
IF (nPartIdx < 1) OR (nPartIdx > nPartCnt) THEN
    nPartIdx := 1;             // 越界夹到首件，防跨层误读 / clamp to first part
END_IF
END_FUNCTION_BLOCK
