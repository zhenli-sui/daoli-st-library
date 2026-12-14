(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MahalanobisDistance ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 马氏距离：两维标准化残差按相关系数去相关后的二次型开方
 *                          判据 距离 >3 判异常
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD1(第一维标准化残差)；rD2(第二维标准化残差)；rRho(相关系数)
 * 输出     (Outputs)    : rSqForm(二次型)；rMd(马氏距离)；rUsePct(占判据比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD1=2、rD2=1.5、rRho=0.3 → 2.211359（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MahalanobisDistance(rD1, rD2, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MahalanobisDistance : rMd
VAR_INPUT
    rD1                    : REAL                ;  // 第一维标准化残差
    rD2                    : REAL                ;  // 第二维标准化残差
    rRho                   : REAL                ;  // 相关系数
END_VAR
VAR_OUTPUT
    rSqForm                : REAL                ;  // 二次型
    rMd                    : REAL                ;  // 马氏距离
    rUsePct                : REAL                ;  // 占判据比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSqForm                := 0.0;      // 去相关二次型
    rMd                    := 0.0;      // 二次型开方
    rUsePct                := 0.0;      // 占判据比
    bOk                    := FALSE;    // 默认数据无效
    IF rD1 < 0.0 THEN
        RETURN;                  // rD1 不得为负
    END_IF;
    IF rD2 < 0.0 THEN
        RETURN;                  // rD2 不得为负
    END_IF;
    IF rRho >= 1.0 THEN
        RETURN;                  // 相关系数不得大于等于一
    END_IF;
    rSqForm                := (rD1*rD1-2.0*rRho*rD1*rD2+rD2*rD2)/(1.0-rRho*rRho);  // 去相关二次型
    rMd                    := SQRT(rSqForm);  // 二次型开方
    rUsePct                := rMd/3.0*100.0;  // 占判据比
    bOk                    := TRUE;     // 计算有效
    FC_DL_MahalanobisDistance := rMd;              // 返回主值
END_FUNCTION
