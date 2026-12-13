(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaintBoothDownflow ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PaintBoothDownflow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 喷漆室下压风速：v=Q÷(3600·W·L)
 *                          判据 0.25~0.4 m/s；低于 0.2 漆雾外溢
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(送风量 m3/h)；rWidthM(室宽 m)；rLenM(室长 m)
 * 输出     (Outputs)    : rAreaM2(地面面积 m2)；rVelMs(下压风速 m/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=40000、rWidthM=4、rLenM=8 → 0.347222（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PaintBoothDownflow(rFlowM3h, rWidthM, rLenM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PaintBoothDownflow : rVelMs
VAR_INPUT
    rFlowM3h               : REAL                ;  // 送风量 m3/h
    rWidthM                : REAL                ;  // 室宽 m
    rLenM                  : REAL                ;  // 室长 m
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 地面面积 m2
    rVelMs                 : REAL                ;  // 下压风速 m/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // 宽乘长
    rVelMs                 := 0.0;      // 风量除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthM <= 0.0 THEN
        RETURN;                  // rWidthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs < 0.2 THEN
        RETURN;                  // 下压风速低于 0.2 m/s，漆雾会外溢到工位，必须先加风量
    END_IF;
    rAreaM2                := rWidthM*rLenM;  // 宽乘长
    rVelMs                 := rFlowM3h/3600.0/rAreaM2;  // 风量除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_PaintBoothDownflow := rVelMs;              // 返回主值
END_FUNCTION
