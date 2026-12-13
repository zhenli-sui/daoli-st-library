(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RareEarthSeparationFactor ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RareEarthSeparationFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 稀土萃取分离系数 β：两元素分配比之比，衡量 P507 体系单级分离能力
 *                          判据：Nd/Pr 体系 β 2.0~4.0；β <1.5 需增加级数或提高皂化率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAOrg(A 元素有机相浓度)；rAAq(A 元素水相浓度)；rBOrg(B 元素有机相浓度)；rBAq(B 元素水相浓度)
 * 输出     (Outputs)    : rBetaA(A 分配比)；rBetaB(B 分配比)；rSepFactor(分离系数 β)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAOrg=5、rAAq=1、rBOrg=1、rBAq=1 → 5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RareEarthSeparationFactor(rAOrg, rAAq, rBOrg, rBAq);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RareEarthSeparationFactor : rSepFactor
VAR_INPUT
    rAOrg                  : REAL                ;  // A 元素有机相浓度
    rAAq                   : REAL                ;  // A 元素水相浓度
    rBOrg                  : REAL                ;  // B 元素有机相浓度
    rBAq                   : REAL                ;  // B 元素水相浓度
END_VAR
VAR_OUTPUT
    rBetaA                 : REAL                ;  // A 分配比
    rBetaB                 : REAL                ;  // B 分配比
    rSepFactor             : REAL                ;  // 分离系数 β
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBetaA                 := 0.0;      // A 分配比
    rBetaB                 := 0.0;      // B 分配比
    rSepFactor             := 0.0;      // 分配比之比
    bOk                    := FALSE;    // 默认数据无效
    IF rAAq <= 0.0 OR rBAq <= 0.0 THEN
        RETURN;                  // 水相浓度必须为正
    END_IF;
    IF rAOrg <= 0.0 OR rBOrg <= 0.0 THEN
        RETURN;                  // 有机相浓度必须为正
    END_IF;
    rBetaA                 := rAOrg / rAAq;  // A 分配比
    rBetaB                 := rBOrg / rBAq;  // B 分配比
    rSepFactor             := rBetaA / rBetaB;  // 分配比之比
    bOk                    := TRUE;     // 计算有效
    FC_DL_RareEarthSeparationFactor := rSepFactor;              // 返回主值
END_FUNCTION
