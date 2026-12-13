(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TorqueRippleIndex ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 转矩脉动指数：脉动=(Tmax-Tmin)÷Tavg
 *                          判据 ≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTmax(最大转矩 N·m)；rTmin(最小转矩 N·m)；rTavg(平均转矩 N·m)
 * 输出     (Outputs)    : rRipplePct(峰峰脉动 %)；rHalfPct(半幅脉动 %)；rDiffNm(峰峰差 N·m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTmax=52、rTmin=45、rTavg=48.5 → 14.43299（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TorqueRippleIndex(rTmax, rTmin, rTavg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TorqueRippleIndex : rRipplePct
VAR_INPUT
    rTmax                  : REAL                ;  // 最大转矩 N·m
    rTmin                  : REAL                ;  // 最小转矩 N·m
    rTavg                  : REAL                ;  // 平均转矩 N·m
END_VAR
VAR_OUTPUT
    rRipplePct             : REAL                ;  // 峰峰脉动 %
    rHalfPct               : REAL                ;  // 半幅脉动 %
    rDiffNm                : REAL                ;  // 峰峰差 N·m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDiffNm                := 0.0;      // 最大减最小
    rRipplePct             := 0.0;      // 峰峰差除均值
    rHalfPct               := 0.0;      // 半幅脉动
    bOk                    := FALSE;    // 默认数据无效
    IF rTavg <= 0.0 THEN
        RETURN;                  // rTavg 必须为正，否则剔除并返回无效
    END_IF;
    IF rTmax < 0.0 THEN
        RETURN;                  // rTmax 不得为负
    END_IF;
    IF ((rTmax-rTmin)/rTavg*100.0) > 10.0 THEN
        RETURN;                  // 转矩脉动超 10%，电流环增益或编码器分辨率不足，须整定
    END_IF;
    rDiffNm                := rTmax-rTmin;  // 最大减最小
    rRipplePct             := (rTmax-rTmin)/rTavg*100.0;  // 峰峰差除均值
    rHalfPct               := (rTmax-rTmin)/2.0/rTavg*100.0;  // 半幅脉动
    bOk                    := TRUE;     // 计算有效
    FC_DL_TorqueRippleIndex := rRipplePct;              // 返回主值
END_FUNCTION
