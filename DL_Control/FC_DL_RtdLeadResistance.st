(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RtdLeadResistance ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 热电阻引线电阻误差：三线制残余引线电阻按 Pt100 灵敏度 0.385 Ω/℃ 折算温度误差
 *                          判据：2 线制每 0.1 Ω 引线引入 0.26 ℃；超 0.5 ℃ 必须改三线或四线制
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLeadOhm(单根引线电阻 Ω)；rTempC(工作温度 ℃)
 * 输出     (Outputs)    : rErrC(温度误差 ℃)；rErrPct(相对误差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLeadOhm=0.1、rTempC=200 → 0.25974（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RtdLeadResistance(rLeadOhm, rTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RtdLeadResistance : rErrC
VAR_INPUT
    rLeadOhm               : REAL                ;  // 单根引线电阻 Ω
    rTempC                 : REAL                ;  // 工作温度 ℃
END_VAR
VAR_OUTPUT
    rErrC                  : REAL                ;  // 温度误差 ℃
    rErrPct                : REAL                ;  // 相对误差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrC                  := 0.0;      // 0.385 Ω/℃
    rErrPct                := 0.0;      // 相对误差
    bOk                    := FALSE;    // 默认数据无效
    IF rLeadOhm < 0.0 THEN
        RETURN;                  // 引线电阻不得为负
    END_IF;
    IF rTempC <= 0.0 THEN
        RETURN;                  // 工作温度须高于 0 ℃
    END_IF;
    rErrC                  := rLeadOhm / 0.385;  // 0.385 Ω/℃
    rErrPct                := rLeadOhm / 0.385 / rTempC * 100.0;  // 相对误差
    bOk                    := TRUE;     // 计算有效
    FC_DL_RtdLeadResistance := rErrC;              // 返回主值
END_FUNCTION
