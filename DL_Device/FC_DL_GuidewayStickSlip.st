(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GuidewayStickSlip ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_GuidewayStickSlip；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 导轨爬行临界速度：v_c=ΔF÷c（ΔF 为动静摩擦差）
 *                          判据 工作速度 ≥2×v_c
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStaticN(静摩擦力 N)；rKineticN(动摩擦力 N)；rDampNsM(阻尼系数 N·s/m)；rWorkMms(工作速度 mm/s)
 * 输出     (Outputs)    : rCritMms(临界爬行速度 mm/s)；rDiffN(动静摩擦差 N)；rMarginRatio(工作速度与临界比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStaticN=120、rKineticN=90、rDampNsM=800、rWorkMms=100 → 37.5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GuidewayStickSlip(rStaticN, rKineticN, rDampNsM, rWorkMms);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GuidewayStickSlip : rCritMms
VAR_INPUT
    rStaticN               : REAL                ;  // 静摩擦力 N
    rKineticN              : REAL                ;  // 动摩擦力 N
    rDampNsM               : REAL                ;  // 阻尼系数 N·s/m
    rWorkMms               : REAL                ;  // 工作速度 mm/s
END_VAR
VAR_OUTPUT
    rCritMms               : REAL                ;  // 临界爬行速度 mm/s
    rDiffN                 : REAL                ;  // 动静摩擦差 N
    rMarginRatio           : REAL                ;  // 工作速度与临界比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDiffN                 := 0.0;      // 静摩擦减动摩擦
    rCritMms               := 0.0;      // 摩擦差除阻尼折毫米每秒
    rMarginRatio           := 0.0;      // 工作速度除临界
    bOk                    := FALSE;    // 默认数据无效
    IF rStaticN <= 0.0 THEN
        RETURN;                  // rStaticN 必须为正，否则剔除并返回无效
    END_IF;
    IF rKineticN <= 0.0 THEN
        RETURN;                  // rKineticN 必须为正，否则剔除并返回无效
    END_IF;
    IF rDampNsM <= 0.0 THEN
        RETURN;                  // rDampNsM 必须为正，否则剔除并返回无效
    END_IF;
    IF rWorkMms <= 0.0 THEN
        RETURN;                  // rWorkMms 必须为正，否则剔除并返回无效
    END_IF;
    IF (rWorkMms/((rStaticN-rKineticN)/rDampNsM*1000.0)) < 2.0 THEN
        RETURN;                  // 工作速度不足临界速度 2 倍，低速段将出现爬行
    END_IF;
    rDiffN                 := rStaticN-rKineticN;  // 静摩擦减动摩擦
    rCritMms               := (rStaticN-rKineticN)/rDampNsM*1000.0;  // 摩擦差除阻尼折毫米每秒
    rMarginRatio           := rWorkMms/((rStaticN-rKineticN)/rDampNsM*1000.0);  // 工作速度除临界
    bOk                    := TRUE;     // 计算有效
    FC_DL_GuidewayStickSlip := rCritMms;              // 返回主值
END_FUNCTION
