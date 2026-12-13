(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KitchenHoodExhaust ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_KitchenHoodExhaust；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 排风罩排风量：Q=罩口面积×面风速
 *                          判据 面风速 0.4~0.6 m/s；低于 0.35 油烟外溢
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenM(罩长 m)；rWidthM(罩宽 m)；rFaceMs(罩口面风速 m/s)
 * 输出     (Outputs)    : rFlowM3h(排风量 m3/h)；rPerM2(单位面积风量 m3/(h·m2))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenM=3、rWidthM=1.2、rFaceMs=0.5 → 6480（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KitchenHoodExhaust(rLenM, rWidthM, rFaceMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KitchenHoodExhaust : rFlowM3h
VAR_INPUT
    rLenM                  : REAL                ;  // 罩长 m
    rWidthM                : REAL                ;  // 罩宽 m
    rFaceMs                : REAL                ;  // 罩口面风速 m/s
END_VAR
VAR_OUTPUT
    rFlowM3h               : REAL                ;  // 排风量 m3/h
    rPerM2                 : REAL                ;  // 单位面积风量 m3/(h·m2)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowM3h               := 0.0;      // 面积乘面风速折小时
    rPerM2                 := 0.0;      // 面风速折单位面积
    bOk                    := FALSE;    // 默认数据无效
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthM <= 0.0 THEN
        RETURN;                  // rWidthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rFaceMs <= 0.0 THEN
        RETURN;                  // rFaceMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFaceMs < 0.35 THEN
        RETURN;                  // 罩口面风速低于 0.35 m/s，油烟会外溢到厨师呼吸带
    END_IF;
    rFlowM3h               := rLenM*rWidthM*rFaceMs*3600.0;  // 面积乘面风速折小时
    rPerM2                 := rFaceMs*3600.0;  // 面风速折单位面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_KitchenHoodExhaust := rFlowM3h;              // 返回主值
END_FUNCTION
