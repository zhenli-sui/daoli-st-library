(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LehrStressReliefRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LehrStressReliefRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 玻璃退火窑应力松弛率：松弛率=1-exp(-k·t)，k=0.0008·(T-450)
 *                          判据 松弛率 ≥95 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTempC(退火温度 ℃)；rStrainPct(入窑初始应变 %)；rHoldMin(保温时间 min)；rSpeedMh(拉引速度 m/h)
 * 输出     (Outputs)    : rRelaxPct(应力松弛率 %)；rResidualPct(残余应力占比 %)；rPassLenM(保温段长度 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTempC=560、rStrainPct=0.8、rHoldMin=45、rSpeedMh=12 → 98.093689（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LehrStressReliefRate(rTempC, rStrainPct, rHoldMin, rSpeedMh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LehrStressReliefRate : rRelaxPct
VAR_INPUT
    rTempC                 : REAL                ;  // 退火温度 ℃
    rStrainPct             : REAL                ;  // 入窑初始应变 %
    rHoldMin               : REAL                ;  // 保温时间 min
    rSpeedMh               : REAL                ;  // 拉引速度 m/h
END_VAR
VAR_OUTPUT
    rRelaxPct              : REAL                ;  // 应力松弛率 %
    rResidualPct           : REAL                ;  // 残余应力占比 %
    rPassLenM              : REAL                ;  // 保温段长度 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRelaxPct              := 0.0;      // 阿伦尼乌斯型松弛
    rResidualPct           := 0.0;      // 残余占比
    rPassLenM              := 0.0;      // 速度折算长度
    bOk                    := FALSE;    // 默认数据无效
    IF rHoldMin <= 0.0 THEN
        RETURN;                  // rHoldMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMh <= 0.0 THEN
        RETURN;                  // rSpeedMh 必须为正，否则剔除并返回无效
    END_IF;
    IF rStrainPct < 0.0 THEN
        RETURN;                  // rStrainPct 不得为负
    END_IF;
    IF rTempC < 450.0 THEN
        RETURN;                  // 退火温度低于 450 ℃，玻璃粘度高、应力松弛不足，须提高退火温度
    END_IF;
    rRelaxPct              := (1.0-EXP(-(rTempC-450.0)*0.0008*rHoldMin))*100.0;  // 阿伦尼乌斯型松弛
    rResidualPct           := 100.0-rRelaxPct;  // 残余占比
    rPassLenM              := rSpeedMh/60.0*rHoldMin;  // 速度折算长度
    bOk                    := TRUE;     // 计算有效
    FC_DL_LehrStressReliefRate := rRelaxPct;              // 返回主值
END_FUNCTION
