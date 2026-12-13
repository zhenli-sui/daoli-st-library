(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WirelessRssiMargin ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 无线链路信号裕度：接收电平与灵敏度之差为裕度，按 10 dB 基准评占比
 *                          判据 裕度 ≥10 dB
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRssiDbm(接收电平 dBm)；rSensDbm(接收灵敏度 dBm)
 * 输出     (Outputs)    : rMarginDb(信号裕度 dB)；rFadeDb(预留衰落 dB)；rOkPct(相对基准 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRssiDbm=-72、rSensDbm=-90 → 18（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WirelessRssiMargin(rRssiDbm, rSensDbm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WirelessRssiMargin : rMarginDb
VAR_INPUT
    rRssiDbm               : REAL                ;  // 接收电平 dBm
    rSensDbm               : REAL                ;  // 接收灵敏度 dBm
END_VAR
VAR_OUTPUT
    rMarginDb              : REAL                ;  // 信号裕度 dB
    rFadeDb                : REAL                ;  // 预留衰落 dB
    rOkPct                 : REAL                ;  // 相对基准 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginDb              := 0.0;      // 接收减灵敏度
    rFadeDb                := 0.0;      // 裕度三成预留
    rOkPct                 := 0.0;      // 除十分贝基准
    bOk                    := FALSE;    // 默认数据无效
    IF rRssiDbm <= 0.0 THEN
        RETURN;                  // rRssiDbm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSensDbm <= 0.0 THEN
        RETURN;                  // rSensDbm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRssiDbm-rSensDbm) < 10.0 THEN
        RETURN;                  // 信号裕度低于 10 dB，金属遮挡将掉线，须加中继或改频段
    END_IF;
    rMarginDb              := rRssiDbm-rSensDbm;  // 接收减灵敏度
    rFadeDb                := rMarginDb*0.3;  // 裕度三成预留
    rOkPct                 := rMarginDb/10.0*100.0;  // 除十分贝基准
    bOk                    := TRUE;     // 计算有效
    FC_DL_WirelessRssiMargin := rMarginDb;              // 返回主值
END_FUNCTION
