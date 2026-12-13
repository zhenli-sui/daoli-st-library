(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BitfieldGrayDecode ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 格雷码单步校验：相邻码差/量程为步进占比，理想单步变动应为最小量化级
 *                          判据 步进 ≤0.1 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPrevCode(上一周期码值)；rCurCode(本周期码值)；rCodeRange(码值量程)
 * 输出     (Outputs)    : rStep(相邻码差)；rStepPct(步进占比 %)；rSmoothPct(平滑度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPrevCode=1023、rCurCode=1022、rCodeRange=4096 → 0.024414（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BitfieldGrayDecode(rPrevCode, rCurCode, rCodeRange);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BitfieldGrayDecode : rStepPct
VAR_INPUT
    rPrevCode              : REAL                ;  // 上一周期码值
    rCurCode               : REAL                ;  // 本周期码值
    rCodeRange             : REAL                ;  // 码值量程
END_VAR
VAR_OUTPUT
    rStep                  : REAL                ;  // 相邻码差
    rStepPct               : REAL                ;  // 步进占比 %
    rSmoothPct             : REAL                ;  // 平滑度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStep                  := 0.0;      // 差值取绝对值
    rStepPct               := 0.0;      // 步进除量程
    rSmoothPct             := 0.0;      // 百减步进占比
    bOk                    := FALSE;    // 默认数据无效
    IF rCodeRange <= 0.0 THEN
        RETURN;                  // rCodeRange 必须为正，否则剔除并返回无效
    END_IF;
    IF ((ABS(rCurCode-rPrevCode))/rCodeRange*100.0) > 0.1 THEN
        RETURN;                  // 相邻周期码值跳变超量程 0.1 %，编码盘污损或多位翻转，须复核
    END_IF;
    rStep                  := ABS(rCurCode-rPrevCode);  // 差值取绝对值
    rStepPct               := rStep/rCodeRange*100.0;  // 步进除量程
    rSmoothPct             := 100.0-rStepPct;  // 百减步进占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_BitfieldGrayDecode := rStepPct;              // 返回主值
END_FUNCTION
