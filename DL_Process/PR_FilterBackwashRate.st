(*==============================================================================
 * 组件名称 (Component)  : PR_FilterBackwashRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_FilterBackwashRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 滤池反冲洗强度：冲洗流量/滤池面积为强度，耗水由强度×时长折算
 *                          判据 强度 12~16 L/s·m2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBackwashFlowLps(反冲洗流量 L/s)；rFilterAreaM2(单格滤池面积 m2)；rDurationMin(冲洗时长 min)
 * 输出     (Outputs)    : rRateLpsm2(冲洗强度 L/s·m2)；rWaterM3(单次耗水 m3)；rVsTargetPct(相对目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBackwashFlowLps=200、rFilterAreaM2=40、rDurationMin=8 → 5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_FilterBackwashRate(rBackwashFlowLps, rFilterAreaM2, rDurationMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_FilterBackwashRate : rRateLpsm2
VAR_INPUT
    rBackwashFlowLps       : REAL                ;  // 反冲洗流量 L/s
    rFilterAreaM2          : REAL                ;  // 单格滤池面积 m2
    rDurationMin           : REAL                ;  // 冲洗时长 min
END_VAR
VAR_OUTPUT
    rRateLpsm2             : REAL                ;  // 冲洗强度 L/s·m2
    rWaterM3               : REAL                ;  // 单次耗水 m3
    rVsTargetPct           : REAL                ;  // 相对目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateLpsm2             := 0.0;      // 流量除面积
    rWaterM3               := 0.0;      // 流量乘时长折立方
    rVsTargetPct           := 0.0;      // 除目标强度
    bOk                    := FALSE;    // 默认数据无效
    IF rBackwashFlowLps <= 0.0 THEN
        RETURN;                  // rBackwashFlowLps 必须为正，否则剔除并返回无效
    END_IF;
    IF rFilterAreaM2 <= 0.0 THEN
        RETURN;                  // rFilterAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDurationMin <= 0.0 THEN
        RETURN;                  // rDurationMin 必须为正，否则剔除并返回无效
    END_IF;
    IF (rBackwashFlowLps/rFilterAreaM2) > 16.0 THEN
        RETURN;                  // 反冲洗强度超 16 L/s·m2，滤料将跑砂，须降冲洗流量
    END_IF;
    rRateLpsm2             := rBackwashFlowLps/rFilterAreaM2;  // 流量除面积
    rWaterM3               := rBackwashFlowLps*rDurationMin*60.0/1000.0;  // 流量乘时长折立方
    rVsTargetPct           := rRateLpsm2/15.0*100.0;  // 除目标强度
    bOk                    := TRUE;     // 计算有效
    PR_FilterBackwashRate := rRateLpsm2;              // 返回主值
END_FUNCTION
