(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagRulDegradationCalc
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   基于线性退化速率的剩余寿命（RUL）外推。
 *   按当前退化量、单位时间退化速率与失效阈值算剩余可用小时，
 *   并按预警裕度给出提前报警，供预测性维护排程。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据线性退化外推（general path model 简化）与预警裕度设置实践
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 退化量任意实数；速率须为正；阈值须大于当前值；裕度 1..50 %
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rCurrent          : REAL ｜ 当前退化量
// [IN] rRatePerH         : REAL ｜ 退化速率 /h
// [IN] rThreshold        : REAL ｜ 失效阈值
// [IN] rWarnMarginPct    : REAL ｜ 预警裕度 %
// [OUT] rRulH             : REAL ｜ 剩余寿命 h
// [OUT] bWarn             : BOOL ｜ 进入预警
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: RUL=(thr-cur)/rate；RUL<=thr*1%*margin 判预警（按寿命比例）
// 调用示例 / usage:
//   bOk := FC_DL_DiagRulDegradationCalc(7.2, 0.02, 9.0, 10.0, rRul, bWarn);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagRulDegradationCalc : BOOL
VAR_INPUT
        rCurrent      : REAL ;  // 当前退化量
        rRatePerH     : REAL ;  // 退化速率 /h
        rThreshold    : REAL ;  // 失效阈值
        rWarnMarginPct: REAL ;  // 预警裕度 %

END_VAR
VAR_OUTPUT
        rRulH : REAL ;  // 剩余寿命 h
        bWarn : BOOL ;  // 预警
        bOk   : BOOL ;  // 参数合法

END_VAR
VAR
        rRemain : REAL ;  // 剩余退化量
        rLife   : REAL ;  // 总寿命 h
END_VAR
        rRulH := 0.0;
        bWarn := FALSE;
        bOk := FALSE;
        IF rRatePerH <= 0.0 THEN
            RETURN;
        END_IF;
        IF (rWarnMarginPct <= 0.0) OR (rWarnMarginPct > 50.0) THEN
            RETURN;
        END_IF;
        (* 阈值不高于当前值说明已失效，RUL 记 0 并强制预警 *)
        IF rThreshold <= rCurrent THEN
            bWarn := TRUE;
            bOk := TRUE;
            FC_DL_DiagRulDegradationCalc := bOk;
            RETURN;
        END_IF;
        rRemain := rThreshold - rCurrent;
        rRulH := rRemain / rRatePerH;
        (* 总寿命用阈值/速率近似，用于按比例设预警线 *)
        rLife := rThreshold / rRatePerH;
        IF rLife > 0.0 THEN
            bWarn := (rRulH / rLife * 100.0) <= rWarnMarginPct;
        END_IF;
        bOk := TRUE;
        FC_DL_DiagRulDegradationCalc := bOk;
END_FUNCTION
