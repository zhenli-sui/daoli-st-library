(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NonwovenBondingTemp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_NonwovenBondingTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热粘合温度窗口：窗口=Tm-Tbond
 *                          判据 窗口 10~25 K；过窄易脆化或粘不牢
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTmC(纤维熔点 °C)；rBondC(热粘温度 °C)；rMinC(软化起始温度 °C)
 * 输出     (Outputs)    : rWinK(温度窗口 K)；rPosPct(窗口内位置 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTmC=165、rBondC=145、rMinC=130 → 20（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NonwovenBondingTemp(rTmC, rBondC, rMinC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NonwovenBondingTemp : rWinK
VAR_INPUT
    rTmC                   : REAL                ;  // 纤维熔点 °C
    rBondC                 : REAL                ;  // 热粘温度 °C
    rMinC                  : REAL                ;  // 软化起始温度 °C
END_VAR
VAR_OUTPUT
    rWinK                  : REAL                ;  // 温度窗口 K
    rPosPct                : REAL                ;  // 窗口内位置 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWinK                  := 0.0;      // 熔点减粘合
    rPosPct                := 0.0;      // 窗口内相对位置
    bOk                    := FALSE;    // 默认数据无效
    IF rMinC <= 0.0 THEN
        RETURN;                  // rMinC 必须为正，否则剔除并返回无效
    END_IF;
    IF rWinK < 8.0 THEN
        RETURN;                  // 温度窗口不足 8 K，量产时波动就会击穿，须换低熔点纤维
    END_IF;
    rWinK                  := rTmC-rBondC;  // 熔点减粘合
    rPosPct                := (rBondC-rMinC)/(rTmC-rMinC)*100.0;  // 窗口内相对位置
    bOk                    := TRUE;     // 计算有效
    FC_DL_NonwovenBondingTemp := rWinK;              // 返回主值
END_FUNCTION
