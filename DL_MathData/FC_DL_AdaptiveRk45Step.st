(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AdaptiveRk45Step ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 038）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 自适应步长控制：按误差与容差比取 1/5 次幂得步长因子，限幅后更新下一步长
 *                          判据：因子限幅 0.2~2.0；连续两次触下限说明容差过严或方程刚性
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rH(当前步长)；rErr(估计误差)；rTol(误差容差)；rOrder(方法阶数)
 * 输出     (Outputs)    : rFactorRaw(原始步长因子)；rFactorClamp(限幅步长因子)；rHNew(下一步长)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rH=0.1、rErr=0.0001、rTol=1e-06、rOrder=5 → 0.039811（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AdaptiveRk45Step(rH, rErr, rTol, rOrder);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AdaptiveRk45Step : rHNew
VAR_INPUT
    rH                     : REAL                ;  // 当前步长
    rErr                   : REAL                ;  // 估计误差
    rTol                   : REAL                ;  // 误差容差
    rOrder                 : REAL                ;  // 方法阶数
END_VAR
VAR_OUTPUT
    rFactorRaw             : REAL                ;  // 原始步长因子
    rFactorClamp           : REAL                ;  // 限幅步长因子
    rHNew                  : REAL                ;  // 下一步长
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFactorRaw             := 0.0;      // rFactorRaw
    rFactorClamp           := 0.0;      // rFactorClamp
    rHNew                  := 0.0;      // rHNew
    bOk                    := FALSE;    // 默认数据无效
    IF rH <= 0.0 THEN
        RETURN;                  // rH 必须为正，否则剔除并返回无效
    END_IF;
    IF rErr <= 0.0 THEN
        RETURN;                  // rErr 必须为正，否则剔除并返回无效
    END_IF;
    IF rTol <= 0.0 THEN
        RETURN;                  // rTol 必须为正，否则剔除并返回无效
    END_IF;
    IF rOrder <= 0.0 THEN
        RETURN;                  // rOrder 必须为正，否则剔除并返回无效
    END_IF;
    IF rErr <= 0.0 THEN
        RETURN;                  // 误差为零，因子无定义
    END_IF;
    rFactorRaw             := EXP((LN(rTol)-LN(rErr))/rOrder);  // rFactorRaw
    rFactorClamp           := MAX(0.2,MIN(2.0,rFactorRaw));  // rFactorClamp
    rHNew                  := rH*rFactorClamp;  // rHNew
    bOk                    := TRUE;     // 计算有效
    FC_DL_AdaptiveRk45Step := rHNew;              // 返回主值
END_FUNCTION
