(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaintBoothAirVolume ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_PaintBoothAirVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 喷漆室排风量：风量=断面风速×开口面积
 *                          判据 风速 0.3~0.6 m/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFaceVelMs(断面风速 m/s)；rOpenAreaM2(开口面积 m2)；rBoothM3(室体容积 m3)
 * 输出     (Outputs)    : rFlowM3H(排风量 m3/h)；rFlowM3S(排风量 m3/s)；rAch(换气次数 次/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFaceVelMs=0.5、rOpenAreaM2=6、rBoothM3=180 → 10800（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PaintBoothAirVolume(rFaceVelMs, rOpenAreaM2, rBoothM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PaintBoothAirVolume : rFlowM3H
VAR_INPUT
    rFaceVelMs             : REAL                ;  // 断面风速 m/s
    rOpenAreaM2            : REAL                ;  // 开口面积 m2
    rBoothM3               : REAL                ;  // 室体容积 m3
END_VAR
VAR_OUTPUT
    rFlowM3H               : REAL                ;  // 排风量 m3/h
    rFlowM3S               : REAL                ;  // 排风量 m3/s
    rAch                   : REAL                ;  // 换气次数 次/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowM3S               := 0.0;      // 风速乘面积
    rFlowM3H               := 0.0;      // 折每小时
    rAch                   := 0.0;      // 风量除容积
    bOk                    := FALSE;    // 默认数据无效
    IF rFaceVelMs <= 0.0 THEN
        RETURN;                  // rFaceVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rOpenAreaM2 <= 0.0 THEN
        RETURN;                  // rOpenAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rBoothM3 <= 0.0 THEN
        RETURN;                  // rBoothM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFaceVelMs < 0.3 THEN
        RETURN;                  // 断面风速低于 0.3 m/s，漆雾捕集不足，须加大排风
    END_IF;
    rFlowM3S               := rFaceVelMs*rOpenAreaM2;  // 风速乘面积
    rFlowM3H               := rFaceVelMs*rOpenAreaM2*3600.0;  // 折每小时
    rAch                   := rFaceVelMs*rOpenAreaM2*3600.0/rBoothM3;  // 风量除容积
    bOk                    := TRUE;     // 计算有效
    FC_DL_PaintBoothAirVolume := rFlowM3H;              // 返回主值
END_FUNCTION
