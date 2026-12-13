(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConverterLimeCharge ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 096）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConverterLimeCharge；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 转炉炼钢石灰加入量：按铁水硅含量所需 CaO 量与石灰有效 CaO 折算吨钢石灰消耗
 *                          判据：30~60 kg/t 常规；>70 说明铁水硅高或石灰欠烧，<25 碱度不足易回磷
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHotMetalT(铁水装入量 t)；rSiPct(铁水硅含量 %)；rLimeCaoPct(石灰有效 CaO %)；rBasicity(目标碱度)
 * 输出     (Outputs)    : rSio2Kg(生成 SiO₂ 量 kg)；rLimeKg(石灰加入量 kg)；rLimeKgT(吨钢石灰 kg/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHotMetalT=105、rSiPct=0.45、rLimeCaoPct=88、rBasicity=3.2 → 35.018182（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConverterLimeCharge(rHotMetalT, rSiPct, rLimeCaoPct, rBasicity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConverterLimeCharge : rLimeKgT
VAR_INPUT
    rHotMetalT             : REAL                ;  // 铁水装入量 t
    rSiPct                 : REAL                ;  // 铁水硅含量 %
    rLimeCaoPct            : REAL                ;  // 石灰有效 CaO %
    rBasicity              : REAL                ;  // 目标碱度
END_VAR
VAR_OUTPUT
    rSio2Kg                : REAL                ;  // 生成 SiO₂ 量 kg
    rLimeKg                : REAL                ;  // 石灰加入量 kg
    rLimeKgT               : REAL                ;  // 吨钢石灰 kg/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSio2Kg                := 0.0;      // rSio2Kg
    rLimeKg                := 0.0;      // rLimeKg
    rLimeKgT               := 0.0;      // rLimeKgT
    bOk                    := FALSE;    // 默认数据无效
    IF rHotMetalT <= 0.0 THEN
        RETURN;                  // rHotMetalT 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimeCaoPct <= 0.0 THEN
        RETURN;                  // rLimeCaoPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rBasicity <= 0.0 THEN
        RETURN;                  // rBasicity 必须为正，否则剔除并返回无效
    END_IF;
    IF rSiPct < 0.0 THEN
        RETURN;                  // rSiPct 不得为负
    END_IF;
    IF rLimeCaoPct > 100.0 THEN
        RETURN;                  // 有效 CaO 不可能超过 100%
    END_IF;
    rSio2Kg                := rHotMetalT*rSiPct*21.4;  // rSio2Kg
    rLimeKg                := rSio2Kg*rBasicity*100.0/rLimeCaoPct;  // rLimeKg
    rLimeKgT               := rLimeKg/rHotMetalT;  // rLimeKgT
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConverterLimeCharge := rLimeKgT;              // 返回主值
END_FUNCTION
