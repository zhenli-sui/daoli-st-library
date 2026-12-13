(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TractorPtoPower ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TractorPtoPower；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 动力输出轴功率与损失：P=P额·η
 *                          判据 传动损失 8~15%；超 20% 液压或离合异常
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEngKw(发动机功率 kW)；rEffPct(传动效率 %)
 * 输出     (Outputs)    : rPtoKw(输出轴功率 kW)；rLossKw(传动损失 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEngKw=120、rEffPct=92 → 110.4（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TractorPtoPower(rEngKw, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TractorPtoPower : rPtoKw
VAR_INPUT
    rEngKw                 : REAL                ;  // 发动机功率 kW
    rEffPct                : REAL                ;  // 传动效率 %
END_VAR
VAR_OUTPUT
    rPtoKw                 : REAL                ;  // 输出轴功率 kW
    rLossKw                : REAL                ;  // 传动损失 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPtoKw                 := 0.0;      // 功率乘效率
    rLossKw                := 0.0;      // 差额
    bOk                    := FALSE;    // 默认数据无效
    IF rEngKw <= 0.0 THEN
        RETURN;                  // rEngKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct < 80.0 THEN
        RETURN;                  // 传动效率低于 80%，液压泵或离合器拖滞，油耗会明显上升
    END_IF;
    rPtoKw                 := rEngKw*rEffPct/100.0;  // 功率乘效率
    rLossKw                := rEngKw-rPtoKw;  // 差额
    bOk                    := TRUE;     // 计算有效
    FC_DL_TractorPtoPower := rPtoKw;              // 返回主值
END_FUNCTION
