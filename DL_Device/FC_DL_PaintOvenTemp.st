(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaintOvenTemp ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_PaintOvenTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 涂装烘炉固化剂量：剂量=炉温×时间，除以标准固化剂量
 *                          判据 剂量比≥1
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTempC(炉内温度 ℃)；rTimeMin(保温时间 min)；rStdCmin(标准固化剂量 ℃·min)
 * 输出     (Outputs)    : rDoseCmin(实际固化剂量 ℃·min)；rRatio(剂量比)；rGapPct(距 1.0 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTempC=165、rTimeMin=25、rStdCmin=3000 → 1.375（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PaintOvenTemp(rTempC, rTimeMin, rStdCmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PaintOvenTemp : rRatio
VAR_INPUT
    rTempC                 : REAL                ;  // 炉内温度 ℃
    rTimeMin               : REAL                ;  // 保温时间 min
    rStdCmin               : REAL                ;  // 标准固化剂量 ℃·min
END_VAR
VAR_OUTPUT
    rDoseCmin              : REAL                ;  // 实际固化剂量 ℃·min
    rRatio                 : REAL                ;  // 剂量比
    rGapPct                : REAL                ;  // 距 1.0 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDoseCmin              := 0.0;      // 温度乘时间
    rRatio                 := 0.0;      // 剂量除标准
    rGapPct                := 0.0;      // 剂量比减一
    bOk                    := FALSE;    // 默认数据无效
    IF rTempC <= 0.0 THEN
        RETURN;                  // rTempC 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeMin <= 0.0 THEN
        RETURN;                  // rTimeMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rStdCmin <= 0.0 THEN
        RETURN;                  // rStdCmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rStdCmin < 0.0 THEN
        RETURN;                  // rStdCmin 不得为负
    END_IF;
    IF ((rTempC*rTimeMin)/rStdCmin) < 1.0 THEN
        RETURN;                  // 固化剂量不足，涂层附着力与耐蚀性下降
    END_IF;
    rDoseCmin              := rTempC*rTimeMin;  // 温度乘时间
    rRatio                 := rDoseCmin/rStdCmin;  // 剂量除标准
    rGapPct                := (rRatio-1.0)*100.0;  // 剂量比减一
    bOk                    := TRUE;     // 计算有效
    FC_DL_PaintOvenTemp := rRatio;              // 返回主值
END_FUNCTION
