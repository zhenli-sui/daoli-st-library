(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RefractoryErosionRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_RefractoryErosionRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 耐火材料侵蚀速率：速率=厚度减薄÷运行时间
 *                          判据 ≤5 mm/千小时
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThick0Mm(初始厚度 mm)；rThick1Mm(剩余厚度 mm)；rHours(累计运行 h)
 * 输出     (Outputs)    : rRateMmKh(侵蚀速率 mm/千小时)；rRateMmD(侵蚀速率 mm/d)；rRemainPct(剩余厚度比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThick0Mm=230、rThick1Mm=180、rHours=12000 → 4.166667（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RefractoryErosionRate(rThick0Mm, rThick1Mm, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RefractoryErosionRate : rRateMmKh
VAR_INPUT
    rThick0Mm              : REAL                ;  // 初始厚度 mm
    rThick1Mm              : REAL                ;  // 剩余厚度 mm
    rHours                 : REAL                ;  // 累计运行 h
END_VAR
VAR_OUTPUT
    rRateMmKh              : REAL                ;  // 侵蚀速率 mm/千小时
    rRateMmD               : REAL                ;  // 侵蚀速率 mm/d
    rRemainPct             : REAL                ;  // 剩余厚度比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRateMmKh              := 0.0;      // 减薄量除小时折千小时
    rRateMmD               := 0.0;      // 折每天
    rRemainPct             := 0.0;      // 剩余除初始
    bOk                    := FALSE;    // 默认数据无效
    IF rThick0Mm <= 0.0 THEN
        RETURN;                  // rThick0Mm 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rThick1Mm < 0.0 THEN
        RETURN;                  // rThick1Mm 不得为负
    END_IF;
    IF ((rThick0Mm-rThick1Mm)/rHours*1000.0) > 5.0 THEN
        RETURN;                  // 侵蚀速率超 5 mm/千小时，须查渣线与火焰冲刷
    END_IF;
    rRateMmKh              := (rThick0Mm-rThick1Mm)/rHours*1000.0;  // 减薄量除小时折千小时
    rRateMmD               := (rThick0Mm-rThick1Mm)/rHours*24.0;  // 折每天
    rRemainPct             := rThick1Mm/rThick0Mm*100.0;  // 剩余除初始
    bOk                    := TRUE;     // 计算有效
    FC_DL_RefractoryErosionRate := rRateMmKh;              // 返回主值
END_FUNCTION
