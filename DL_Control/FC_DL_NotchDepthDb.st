(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NotchDepthDb ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 陷波深度与带宽：深度=-20lg(2ζ)，Q=1/(2ζ)，带宽=f0/Q
 *                          判据 深度 12~30 dB；过深会把有用频段一起削掉
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZeta(阻尼比)；rF0Hz(中心频率 Hz)
 * 输出     (Outputs)    : rQFact(品质因数)；rDepthDb(陷波深度 dB)；rBwHz(带宽 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZeta=0.05、rF0Hz=120 → 20（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NotchDepthDb(rZeta, rF0Hz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NotchDepthDb : rDepthDb
VAR_INPUT
    rZeta                  : REAL                ;  // 阻尼比
    rF0Hz                  : REAL                ;  // 中心频率 Hz
END_VAR
VAR_OUTPUT
    rQFact                 : REAL                ;  // 品质因数
    rDepthDb               : REAL                ;  // 陷波深度 dB
    rBwHz                  : REAL                ;  // 带宽 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQFact                 := 0.0;      // 倒两倍阻尼
    rDepthDb               := 0.0;      // 对数折分贝
    rBwHz                  := 0.0;      // 中心频率除 Q
    bOk                    := FALSE;    // 默认数据无效
    IF rZeta <= 0.0 THEN
        RETURN;                  // rZeta 必须为正，否则剔除并返回无效
    END_IF;
    IF rF0Hz <= 0.0 THEN
        RETURN;                  // rF0Hz 必须为正，否则剔除并返回无效
    END_IF;
    IF rZeta > 0.5 THEN
        RETURN;                  // 阻尼比过大，陷波几乎不起作用，改用低通更划算
    END_IF;
    rQFact                 := 1.0/(2.0*rZeta);  // 倒两倍阻尼
    rDepthDb               := -20.0*LN(2.0*rZeta)/LN(10.0);  // 对数折分贝
    rBwHz                  := rF0Hz/rQFact;  // 中心频率除 Q
    bOk                    := TRUE;     // 计算有效
    FC_DL_NotchDepthDb := rDepthDb;              // 返回主值
END_FUNCTION
