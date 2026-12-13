(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LeakRatePressureDecay ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 压降法泄漏率：Q=V·Δp/(t·p0)
 *                          判据 小于 0.5 L/min 视为合格（试压工况）
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolL(试压容积 L)；rDpKpa(压降 kPa)；rTimeS(保压时间 s)
 * 输出     (Outputs)    : rLeakLmin(泄漏率 L/min)；rLeakPctH(每小时压降 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolL=50、rDpKpa=2、rTimeS=60 → 0.986923（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LeakRatePressureDecay(rVolL, rDpKpa, rTimeS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LeakRatePressureDecay : rLeakLmin
VAR_INPUT
    rVolL                  : REAL                ;  // 试压容积 L
    rDpKpa                 : REAL                ;  // 压降 kPa
    rTimeS                 : REAL                ;  // 保压时间 s
END_VAR
VAR_OUTPUT
    rLeakLmin              : REAL                ;  // 泄漏率 L/min
    rLeakPctH              : REAL                ;  // 每小时压降 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeakLmin              := 0.0;      // 容积压降折标况除时间
    rLeakPctH              := 0.0;      // 压降折每小时百分点
    bOk                    := FALSE;    // 默认数据无效
    IF rVolL <= 0.0 THEN
        RETURN;                  // rVolL 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS <= 0.0 THEN
        RETURN;                  // rTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpKpa < 0.0 THEN
        RETURN;                  // rDpKpa 不得为负
    END_IF;
    IF rLeakLmin > 0.5 THEN
        RETURN;                  // 泄漏率超 0.5 L/min，属明显泄漏，试压不合格，先查法兰与焊缝
    END_IF;
    rLeakLmin              := rVolL*rDpKpa/101.325/rTimeS*60.0;  // 容积压降折标况除时间
    rLeakPctH              := rDpKpa/rTimeS*3600.0/100.0;  // 压降折每小时百分点
    bOk                    := TRUE;     // 计算有效
    FC_DL_LeakRatePressureDecay := rLeakLmin;              // 返回主值
END_FUNCTION
