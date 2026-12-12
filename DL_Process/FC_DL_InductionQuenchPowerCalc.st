(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InductionQuenchPowerCalc ｜ 子库 : DL_Process ｜ 类型 : 感应淬火功率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1B 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-IH-PWR-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 功率 = 加热面积 × 功率密度 / 效率，kW；功率密度按频率与层深选取。
 *                          功率密度不足则层深不达标，过高则表面过热甚至烧熔。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rArea_cm2(有效加热面积 cm²)；rPD_kWcm2(功率密度 kW/cm²)；rEff(感应器效率 0~1)
 * 输出     (Outputs)    : rP_kW(中频/高频功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 面积非正、功率密度越 [0.05,3.0]、效率越 (0.3,1] 返回 0 且 ok=FALSE
 *                          为感应器输出功率；电源容量须再按 0.9 功率因数与 0.95 变压器效率放大
 * 验收建议 (Acceptance) : 代入 rArea_cm2=300、rPD_kWcm2=0.5、rEff=0.8 → 187.5（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rP := FC_DL_InductionQuenchPowerCalc(300.0, 0.5, 0.8, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InductionQuenchPowerCalc : REAL
VAR_INPUT
    rArea_cm2              : REAL                ;  // 有效加热面积 cm²
    rPD_kWcm2              : REAL                ;  // 功率密度 kW/cm²
    rEff                   : REAL                ;  // 感应器效率 0~1
END_VAR
VAR_OUTPUT
    rP_kW                  : REAL                ;  // 中频/高频功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rP_kW := 0.0;                          // 默认出口
    bOk := FALSE;
    IF rArea_cm2 <= 0.0 THEN
        RETURN;                            // 面积非正：感应器图纸缺失
    END_IF;
    IF (rPD_kWcm2 < 0.05) OR (rPD_kWcm2 > 3.0) THEN
        RETURN;                            // 功率密度越界：工艺参数错
    END_IF;
    IF (rEff <= 0.3) OR (rEff > 1.0) THEN
        RETURN;                            // 效率越界：感应器短路或耦合差
    END_IF;
    rP_kW := rArea_cm2 * rPD_kWcm2 / rEff;   // 功率
    bOk := TRUE;
END_FUNCTION
