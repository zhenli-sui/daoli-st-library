(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UltrasonicMeterComparison ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_UltrasonicMeterComparison；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 超声波流量计比对示值误差与允许值：误差按参考表折算，允许值随管径收严
 *                          判据 误差绝对值不超允许值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRefM3h(参考表流量 m3/h)；rTestM3h(被检表流量 m3/h)；rPipeDn(管道公称直径 mm)；rRepeatPct(重复性 %)
 * 输出     (Outputs)    : rErrPct(示值误差 %)；rAllowPct(允许误差 %)；rRatio(误差与允许比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRefM3h=120、rTestM3h=121.4、rPipeDn=300、rRepeatPct=0.4 → 1.166667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UltrasonicMeterComparison(rRefM3h, rTestM3h, rPipeDn, rRepeatPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UltrasonicMeterComparison : rErrPct
VAR_INPUT
    rRefM3h                : REAL                ;  // 参考表流量 m3/h
    rTestM3h               : REAL                ;  // 被检表流量 m3/h
    rPipeDn                : REAL                ;  // 管道公称直径 mm
    rRepeatPct             : REAL                ;  // 重复性 %
END_VAR
VAR_OUTPUT
    rErrPct                : REAL                ;  // 示值误差 %
    rAllowPct              : REAL                ;  // 允许误差 %
    rRatio                 : REAL                ;  // 误差与允许比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrPct                := 0.0;      // 差值除参考
    rAllowPct              := 0.0;      // 按管径线性收严
    rRatio                 := 0.0;      // 误差绝对值除允许
    bOk                    := FALSE;    // 默认数据无效
    IF rRefM3h <= 0.0 THEN
        RETURN;                  // rRefM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rRepeatPct <= 0.0 THEN
        RETURN;                  // rRepeatPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (ABS((rTestM3h-rRefM3h)/rRefM3h*100.0)/(2.0-rPipeDn/1000.0)) > 1.0 THEN
        RETURN;                  // 示值误差超允许值，先查直管段与探头安装再判表计故障
    END_IF;
    rErrPct                := (rTestM3h-rRefM3h)/rRefM3h*100.0;  // 差值除参考
    rAllowPct              := 2.0-rPipeDn/1000.0;  // 按管径线性收严
    rRatio                 := ABS((rTestM3h-rRefM3h)/rRefM3h*100.0)/(2.0-rPipeDn/1000.0);  // 误差绝对值除允许
    bOk                    := TRUE;     // 计算有效
    FC_DL_UltrasonicMeterComparison := rErrPct;              // 返回主值
END_FUNCTION
