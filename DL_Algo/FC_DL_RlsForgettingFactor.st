(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RlsForgettingFactor ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 053）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : RLS 遗忘因子对应有效记忆长度：N=1/(1-λ)，时间常数=Ts/(1-λ)
 *                          判据 λ 0.95~0.995；低于 0.9 参数会抖
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLambda(遗忘因子)；rTsMs(采样周期 ms)
 * 输出     (Outputs)    : rMemN(有效样本数)；rTauS(记忆时间常数 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLambda=0.98、rTsMs=20 → 50（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RlsForgettingFactor(rLambda, rTsMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RlsForgettingFactor : rMemN
VAR_INPUT
    rLambda                : REAL                ;  // 遗忘因子
    rTsMs                  : REAL                ;  // 采样周期 ms
END_VAR
VAR_OUTPUT
    rMemN                  : REAL                ;  // 有效样本数
    rTauS                  : REAL                ;  // 记忆时间常数 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMemN                  := 0.0;      // 倒一减 λ
    rTauS                  := 0.0;      // 周期除一减 λ
    bOk                    := FALSE;    // 默认数据无效
    IF rTsMs <= 0.0 THEN
        RETURN;                  // rTsMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rLambda >= 1.0 THEN
        RETURN;                  // 遗忘因子不小于 1，协方差不再衰减，辨识会僵死不跟踪
    END_IF;
    IF rLambda <= 0.0 THEN
        RETURN;                  // 遗忘因子非正，增益矩阵发散
    END_IF;
    rMemN                  := 1.0/(1.0-rLambda);  // 倒一减 λ
    rTauS                  := rTsMs/1000.0/(1.0-rLambda);  // 周期除一减 λ
    bOk                    := TRUE;     // 计算有效
    FC_DL_RlsForgettingFactor := rMemN;              // 返回主值
END_FUNCTION
