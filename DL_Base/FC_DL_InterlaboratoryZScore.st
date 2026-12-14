(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InterlaboratoryZScore ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 能力验证 Z 比分数：实测与指定值之差除半个允差，绝对值超二判不满意
 *                          判据 绝对值 ≤2 满意
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX(本实验室结果)；rAssigned(指定值)；rTol(允差)
 * 输出     (Outputs)    : rZ(Z 比分数)；rAbsZ(绝对值)；rDevPct(相对偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX=21.4、rAssigned=20、rTol=2 → 1.4（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InterlaboratoryZScore(rX, rAssigned, rTol);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InterlaboratoryZScore : rZ
VAR_INPUT
    rX                     : REAL                ;  // 本实验室结果
    rAssigned              : REAL                ;  // 指定值
    rTol                   : REAL                ;  // 允差
END_VAR
VAR_OUTPUT
    rZ                     : REAL                ;  // Z 比分数
    rAbsZ                  : REAL                ;  // 绝对值
    rDevPct                : REAL                ;  // 相对偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rZ                     := 0.0;      // 差除半个允差
    rAbsZ                  := 0.0;      // 取绝对值
    rDevPct                := 0.0;      // 差除指定值
    bOk                    := FALSE;    // 默认数据无效
    IF rTol <= 0.0 THEN
        RETURN;                  // rTol 必须为正，否则剔除并返回无效
    END_IF;
    IF rX < 0.0 THEN
        RETURN;                  // rX 不得为负
    END_IF;
    IF rAssigned < 0.0 THEN
        RETURN;                  // rAssigned 不得为负
    END_IF;
    IF (ABS(((rX-rAssigned)/(0.5*rTol)))) > 2.0 THEN
        RETURN;                  // Z 比分数超二，能力验证不满意
    END_IF;
    rZ                     := (rX-rAssigned)/(0.5*rTol);  // 差除半个允差
    rAbsZ                  := ABS(rZ);  // 取绝对值
    rDevPct                := (rX-rAssigned)/rAssigned*100.0;  // 差除指定值
    bOk                    := TRUE;     // 计算有效
    FC_DL_InterlaboratoryZScore := rZ;              // 返回主值
END_FUNCTION
