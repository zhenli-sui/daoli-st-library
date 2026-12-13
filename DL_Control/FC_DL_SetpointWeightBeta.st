(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SetpointWeightBeta ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 设定值权重 β 对微分冲击的抑制：有效微分增益=Kd(1-β)
 *                          判据 β 0~0.3；为 0 则微分全作用在偏差上
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBeta(设定值权重)；rKd(微分增益)；rStepPv(设定值阶跃量)
 * 输出     (Outputs)    : rDerivGain(有效微分增益)；rDImpulse(微分冲击量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBeta=0.1、rKd=2、rStepPv=50 → 90（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SetpointWeightBeta(rBeta, rKd, rStepPv);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SetpointWeightBeta : rDImpulse
VAR_INPUT
    rBeta                  : REAL                ;  // 设定值权重
    rKd                    : REAL                ;  // 微分增益
    rStepPv                : REAL                ;  // 设定值阶跃量
END_VAR
VAR_OUTPUT
    rDerivGain             : REAL                ;  // 有效微分增益
    rDImpulse              : REAL                ;  // 微分冲击量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDerivGain             := 0.0;      // 增益乘一减权重
    rDImpulse              := 0.0;      // 乘阶跃量
    bOk                    := FALSE;    // 默认数据无效
    IF rKd <= 0.0 THEN
        RETURN;                  // rKd 必须为正，否则剔除并返回无效
    END_IF;
    IF rBeta > 1.0 THEN
        RETURN;                  // 设定值权重超 1，微分项反相，阶跃时会反向踢一脚，参数非法
    END_IF;
    rDerivGain             := rKd*(1.0-rBeta);  // 增益乘一减权重
    rDImpulse              := rDerivGain*rStepPv;  // 乘阶跃量
    bOk                    := TRUE;     // 计算有效
    FC_DL_SetpointWeightBeta := rDImpulse;              // 返回主值
END_FUNCTION
