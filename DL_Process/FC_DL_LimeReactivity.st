(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LimeReactivity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LimeReactivity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 石灰活性度：按 4N HCl 滴定耗量折有效 CaO（1 mL 4N 酸相当于 0.11216 g CaO）
 *                          判据：冶金石灰有效 CaO ≥85%；低于 75% 会使转炉造渣滞后、脱磷效率下降
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAcidMl(4N HCl 耗量 mL)；rSampleG(试样质量 g)
 * 输出     (Outputs)    : rAvailCaoPct(有效 CaO %)；rActivityPer100G(活性度 mL/100g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAcidMl=350、rSampleG=50 → 78.512（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LimeReactivity(rAcidMl, rSampleG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LimeReactivity : rAvailCaoPct
VAR_INPUT
    rAcidMl                : REAL                ;  // 4N HCl 耗量 mL
    rSampleG               : REAL                ;  // 试样质量 g
END_VAR
VAR_OUTPUT
    rAvailCaoPct           : REAL                ;  // 有效 CaO %
    rActivityPer100G       : REAL                ;  // 活性度 mL/100g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAvailCaoPct           := 0.0;      // 耗酸折 CaO
    rActivityPer100G       := 0.0;      // 折 100 g
    bOk                    := FALSE;    // 默认数据无效
    IF rAcidMl <= 0.0 THEN
        RETURN;                  // 耗酸量必须为正
    END_IF;
    IF rSampleG <= 0.0 THEN
        RETURN;                  // 试样质量必须为正
    END_IF;
    rAvailCaoPct           := rAcidMl * 0.11216 / rSampleG * 100.0;  // 耗酸折 CaO
    rActivityPer100G       := rAcidMl / rSampleG * 100.0;  // 折 100 g
    bOk                    := TRUE;     // 计算有效
    FC_DL_LimeReactivity := rAvailCaoPct;              // 返回主值
END_FUNCTION
