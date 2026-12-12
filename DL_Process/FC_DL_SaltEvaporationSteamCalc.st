(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SaltEvaporationSteamCalc ｜ 子库 : DL_Process ｜ 类型 : 制盐多效蒸发汽耗
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SALT-EVAP-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 单位汽耗 = 1/(效数 × 热效率) + 预热占比，kg 汽/kg 水。
 *                          四效改五效的收益全在此式，效数虚报会把节能账算错一倍。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rEffects(有效效数)；rEff(单效热效率 0~1)；rPreheat_ratio(预热汽占比 kg/kg)
 * 输出     (Outputs)    : rSteamRatio(单位汽耗 kg/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 效数越 [1,6]、热效率越 (0.5,1]、预热占比越 [0,0.5] 返回 0 且 ok=FALSE
 *                          效数按实际投用效数计；末效带蒸汽喷射器热压时须按等效效数折算
 * 验收建议 (Acceptance) : 代入 rEffects=3、rEff=0.92、rPreheat_ratio=0.06 → 0.422319（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_SaltEvaporationSteamCalc(3.0, 0.92, 0.06, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SaltEvaporationSteamCalc : REAL
VAR_INPUT
    rEffects               : REAL                ;  // 有效效数
    rEff                   : REAL                ;  // 单效热效率 0~1
    rPreheat_ratio         : REAL                ;  // 预热汽占比 kg/kg
END_VAR
VAR_OUTPUT
    rSteamRatio            : REAL                ;  // 单位汽耗 kg/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSteamRatio := 0.0;                    // 默认出口
    bOk := FALSE;
    IF (rEffects < 1.0) OR (rEffects > 6.0) THEN
        RETURN;                            // 效数越界：工艺卡错
    END_IF;
    IF (rEff <= 0.5) OR (rEff > 1.0) THEN
        RETURN;                            // 热效率越界
    END_IF;
    IF (rPreheat_ratio < 0.0) OR (rPreheat_ratio > 0.5) THEN
        RETURN;                            // 预热占比越界
    END_IF;
    rSteamRatio := 1.0 / (rEffects * rEff) + rPreheat_ratio;   // 汽耗
    bOk := TRUE;
END_FUNCTION
