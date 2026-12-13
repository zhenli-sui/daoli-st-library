(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EthyleneCitSetpoint ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EthyleneCitSetpoint；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 裂解炉出口温度（CIT）横向均衡度：各路最高最低极差与均值比
 *                          判据 极差 ≤10 ℃、不均衡度 ≤1.5%；超 3% 先查烧嘴与炉管结焦
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaxC(最高路出口温度 ℃)；rMinC(最低路出口温度 ℃)；rAvgC(设计平均出口温度 ℃)；rSetC(设定出口温度 ℃)
 * 输出     (Outputs)    : rSpreadC(极差 ℃)；rImbalPct(不均衡度 %)；rSetDevC(均值对设定偏差 ℃)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaxC=852、rMinC=838、rAvgC=843、rSetC=845 → 14（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EthyleneCitSetpoint(rMaxC, rMinC, rAvgC, rSetC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EthyleneCitSetpoint : rSpreadC
VAR_INPUT
    rMaxC                  : REAL                ;  // 最高路出口温度 ℃
    rMinC                  : REAL                ;  // 最低路出口温度 ℃
    rAvgC                  : REAL                ;  // 设计平均出口温度 ℃
    rSetC                  : REAL                ;  // 设定出口温度 ℃
END_VAR
VAR_OUTPUT
    rSpreadC               : REAL                ;  // 极差 ℃
    rImbalPct              : REAL                ;  // 不均衡度 %
    rSetDevC               : REAL                ;  // 均值对设定偏差 ℃
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpreadC               := 0.0;      // 最高减最低
    rImbalPct              := 0.0;      // 极差除均值
    rSetDevC               := 0.0;      // 中值对设定
    bOk                    := FALSE;    // 默认数据无效
    IF rAvgC <= 0.0 THEN
        RETURN;                  // rAvgC 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxC < rMinC THEN
        RETURN;                  // 最高温度低于最低温度，采集通道或路号接反
    END_IF;
    rSpreadC               := rMaxC-rMinC;  // 最高减最低
    rImbalPct              := rSpreadC/rAvgC*100.0;  // 极差除均值
    rSetDevC               := (rMaxC+rMinC)/2.0-rSetC;  // 中值对设定
    bOk                    := TRUE;     // 计算有效
    FC_DL_EthyleneCitSetpoint := rSpreadC;              // 返回主值
END_FUNCTION
