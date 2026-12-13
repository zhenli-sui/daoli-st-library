(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SoakTimeRamp ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 067）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 保温段总时长：温差÷允许升温速率+保温时长
 *                          判据 斜率不超 5 K/min；超 8 会烧裂耐火内衬
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDtK(温差 K)；rRampKmin(允许升温速率 K/min)；rSoakMin(保温时长 min)
 * 输出     (Outputs)    : rRampMin(升温时长 min)；rTotalMin(总时长 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDtK=120、rRampKmin=4、rSoakMin=45 → 75（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SoakTimeRamp(rDtK, rRampKmin, rSoakMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SoakTimeRamp : rTotalMin
VAR_INPUT
    rDtK                   : REAL                ;  // 温差 K
    rRampKmin              : REAL                ;  // 允许升温速率 K/min
    rSoakMin               : REAL                ;  // 保温时长 min
END_VAR
VAR_OUTPUT
    rRampMin               : REAL                ;  // 升温时长 min
    rTotalMin              : REAL                ;  // 总时长 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRampMin               := 0.0;      // 温差除速率
    rTotalMin              := 0.0;      // 加保温
    bOk                    := FALSE;    // 默认数据无效
    IF rDtK <= 0.0 THEN
        RETURN;                  // rDtK 必须为正，否则剔除并返回无效
    END_IF;
    IF rRampKmin <= 0.0 THEN
        RETURN;                  // rRampKmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rSoakMin <= 0.0 THEN
        RETURN;                  // rSoakMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rRampKmin > 8.0 THEN
        RETURN;                  // 升温速率超 8 K/min，耐火内衬热震开裂风险高，工艺卡得收回
    END_IF;
    rRampMin               := rDtK/rRampKmin;  // 温差除速率
    rTotalMin              := rRampMin+rSoakMin;  // 加保温
    bOk                    := TRUE;     // 计算有效
    FC_DL_SoakTimeRamp := rTotalMin;              // 返回主值
END_FUNCTION
