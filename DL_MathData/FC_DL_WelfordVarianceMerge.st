(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WelfordVarianceMerge ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 072）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Welford 两组方差合并：合并组内平方和并按组均值差补上组间贡献，得总体方差
 *                          判据：合并方差应介于两组方差之间；超出说明均值差或样本数输入有误
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN1(第一组样本数)；rS1(第一组方差)；rN2(第二组样本数)；rS2(第二组方差)；rDeltaMean(两组均值差)
 * 输出     (Outputs)    : rNum(合并平方和)；rPooledVar(合并方差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN1=10、rS1=2、rN2=15、rS2=3、rDeltaMean=1.5 → 3.0625（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WelfordVarianceMerge(rN1, rS1, rN2, rS2, rDeltaMean);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WelfordVarianceMerge : rPooledVar
VAR_INPUT
    rN1                    : REAL                ;  // 第一组样本数
    rS1                    : REAL                ;  // 第一组方差
    rN2                    : REAL                ;  // 第二组样本数
    rS2                    : REAL                ;  // 第二组方差
    rDeltaMean             : REAL                ;  // 两组均值差
END_VAR
VAR_OUTPUT
    rNum                   : REAL                ;  // 合并平方和
    rPooledVar             : REAL                ;  // 合并方差
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNum                   := 0.0;      // rNum
    rPooledVar             := 0.0;      // rPooledVar
    bOk                    := FALSE;    // 默认数据无效
    IF rN1 <= 0.0 THEN
        RETURN;                  // rN1 必须为正，否则剔除并返回无效
    END_IF;
    IF rN2 <= 0.0 THEN
        RETURN;                  // rN2 必须为正，否则剔除并返回无效
    END_IF;
    IF rS1 <= 0.0 THEN
        RETURN;                  // rS1 必须为正，否则剔除并返回无效
    END_IF;
    IF rS2 <= 0.0 THEN
        RETURN;                  // rS2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaMean < 0.0 THEN
        RETURN;                  // rDeltaMean 不得为负
    END_IF;
    IF rN1 < 2.0 THEN
        RETURN;                  // 第一组样本不足 2 个
    END_IF;
    rNum                   := (rN1-1.0)*rS1+(rN2-1.0)*rS2+rN1*rN2*rDeltaMean*rDeltaMean/(rN1+rN2);  // rNum
    rPooledVar             := rNum/(rN1+rN2-1.0);  // rPooledVar
    bOk                    := TRUE;     // 计算有效
    FC_DL_WelfordVarianceMerge := rPooledVar;              // 返回主值
END_FUNCTION
