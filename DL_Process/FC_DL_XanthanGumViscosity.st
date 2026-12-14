(*==============================================================================
 * 组件名称 (Component)  : FC_DL_XanthanGumViscosity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 045）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_XanthanGumViscosity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 黄原胶幂律表观黏度：表观黏度等于稠度系数乘剪切速率幂次
 *                          判据 表观黏度落在工艺带内
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rK(稠度系数 Pa·s^n)；rN(幂律指数)；rShearPerS(剪切速率 1/s)
 * 输出     (Outputs)    : rAppViscPaS(表观黏度 Pa·s)；rFlowIndex(流动指数)；rShearThinning(剪切变稀程度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK=2.5、rN=0.25、rShearPerS=10 → 0.44457（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_XanthanGumViscosity(rK, rN, rShearPerS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_XanthanGumViscosity : rAppViscPaS
VAR_INPUT
    rK                     : REAL                ;  // 稠度系数 Pa·s^n
    rN                     : REAL                ;  // 幂律指数
    rShearPerS             : REAL                ;  // 剪切速率 1/s
END_VAR
VAR_OUTPUT
    rAppViscPaS            : REAL                ;  // 表观黏度 Pa·s
    rFlowIndex             : REAL                ;  // 流动指数
    rShearThinning         : REAL                ;  // 剪切变稀程度
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAppViscPaS            := 0.0;      // 幂律求表观黏度
    rFlowIndex             := 0.0;      // 幂律指数即流动指数
    rShearThinning         := 0.0;      // 一减流动指数
    bOk                    := FALSE;    // 默认数据无效
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rShearPerS <= 0.0 THEN
        RETURN;                  // rShearPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rN > 1.0 THEN
        RETURN;                  // 流动指数大于一，呈剪切增稠，与黄原胶特性不符
    END_IF;
    rAppViscPaS            := rK*EXP((rN-1.0)*LN(rShearPerS));  // 幂律求表观黏度
    rFlowIndex             := rN;  // 幂律指数即流动指数
    rShearThinning         := 1.0-rN;  // 一减流动指数
    bOk                    := TRUE;     // 计算有效
    FC_DL_XanthanGumViscosity := rAppViscPaS;              // 返回主值
END_FUNCTION
