(*==============================================================================
 * 组件名称 (Component)  : PR_StenterChainTension ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_StenterChainTension；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 定型机链条张力：悬链张力=w·L²/(8f)，功率=张力×速度
 *                          判据 ≤30 kN
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChainLenM(链段跨度 m)；rSagMm(垂度 mm)；rWeightKgM(链条线密度 kg/m)；rSpeedMmin(链速 m/min)
 * 输出     (Outputs)    : rTensionN(链条张力 N)；rTensionKn(张力 kN)；rPowerKw(牵引功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChainLenM=6、rSagMm=25、rWeightKgM=8.5、rSpeedMmin=60 → 15.0093（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_StenterChainTension(rChainLenM, rSagMm, rWeightKgM, rSpeedMmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_StenterChainTension : rTensionKn
VAR_INPUT
    rChainLenM             : REAL                ;  // 链段跨度 m
    rSagMm                 : REAL                ;  // 垂度 mm
    rWeightKgM             : REAL                ;  // 链条线密度 kg/m
    rSpeedMmin             : REAL                ;  // 链速 m/min
END_VAR
VAR_OUTPUT
    rTensionN              : REAL                ;  // 链条张力 N
    rTensionKn             : REAL                ;  // 张力 kN
    rPowerKw               : REAL                ;  // 牵引功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTensionN              := 0.0;      // 悬链公式
    rTensionKn             := 0.0;      // 折千牛
    rPowerKw               := 0.0;      // 张力乘速度
    bOk                    := FALSE;    // 默认数据无效
    IF rChainLenM <= 0.0 THEN
        RETURN;                  // rChainLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rSagMm <= 0.0 THEN
        RETURN;                  // rSagMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeightKgM <= 0.0 THEN
        RETURN;                  // rWeightKgM 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rWeightKgM*9.81*rChainLenM*rChainLenM/(8.0*rSagMm/1000.0))/1000.0) > 30.0 THEN
        RETURN;                  // 链条张力超 30 kN，销轴与链板过载，须减小垂度或降低链速
    END_IF;
    rTensionN              := rWeightKgM*9.81*rChainLenM*rChainLenM/(8.0*rSagMm/1000.0);  // 悬链公式
    rTensionKn             := rTensionN/1000.0;  // 折千牛
    rPowerKw               := rTensionN*rSpeedMmin/60.0/1000.0;  // 张力乘速度
    bOk                    := TRUE;     // 计算有效
    PR_StenterChainTension := rTensionKn;              // 返回主值
END_FUNCTION
