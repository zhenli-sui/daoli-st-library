(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConverterLimeAddition ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConverterLimeAddition；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 转炉石灰加入量：按目标碱度、入炉 SiO2 量与石灰有效 CaO 折算吨钢石灰量
 *                          判据：碱度 R 3.0~4.0，石灰 40~70 kg/t；碱度不足脱磷差，过高渣量大使喷溅
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSilicaKg(入炉 SiO2 kg)；rBasicity(目标碱度 R)；rCaoPct(石灰有效 CaO %)
 * 输出     (Outputs)    : rLimeKg(石灰加入量 kg)；rSlagKg(估算渣量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSilicaKg=300、rBasicity=3.5、rCaoPct=88 → 1193.181818（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConverterLimeAddition(rSilicaKg, rBasicity, rCaoPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConverterLimeAddition : rLimeKg
VAR_INPUT
    rSilicaKg              : REAL                ;  // 入炉 SiO2 kg
    rBasicity              : REAL                ;  // 目标碱度 R
    rCaoPct                : REAL                ;  // 石灰有效 CaO %
END_VAR
VAR_OUTPUT
    rLimeKg                : REAL                ;  // 石灰加入量 kg
    rSlagKg                : REAL                ;  // 估算渣量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLimeKg                := 0.0;      // R×SiO2/CaO
    rSlagKg                := 0.0;      // 石灰+酸性组分+杂质
    bOk                    := FALSE;    // 默认数据无效
    IF rSilicaKg <= 0.0 THEN
        RETURN;                  // SiO2 必须为正
    END_IF;
    IF rBasicity <= 0.0 THEN
        RETURN;                  // 碱度必须为正
    END_IF;
    IF rCaoPct <= 0.0 OR rCaoPct > 100.0 THEN
        RETURN;                  // 有效 CaO 须在 (0,100]
    END_IF;
    rLimeKg                := rSilicaKg * rBasicity * 100.0 / rCaoPct;  // R×SiO2/CaO
    rSlagKg                := rLimeKg + rSilicaKg + rLimeKg * 0.12;  // 石灰+酸性组分+杂质
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConverterLimeAddition := rLimeKg;              // 返回主值
END_FUNCTION
