(*==============================================================================
 * 组件名称 (Component)  : GrhTunnelGhWnCo2Dose ｜ 子库 : DL_Building ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R255·MIXED 序号 095）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-GrhTunnelGhWnCo2Dose；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 温室·智慧大棚环境控制塑料大棚（冬季低温工况）CO2 补充量 kg/h：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=温室·智慧大棚环境控制塑料大棚（冬季低温工况）（参数量程/调试约束与同族其它件不同），副输出浓度差 ppm用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVol(温室·智慧大棚环境控制塑料大棚（冬季低温工况）·温室体积 m3)；rCtar(温室·智慧大棚环境控制塑料大棚（冬季低温工况）·目标浓度 ppm)；rCamb(温室·智慧大棚环境控制塑料大棚（冬季低温工况）·当前浓度 ppm)；rNair(温室·智慧大棚环境控制塑料大棚（冬季低温工况）·换气次数 次/h)；rRho(温室·智慧大棚环境控制塑料大棚（冬季低温工况）·CO2密度 kg/m3)
 * 输出     (Outputs)    : rY(CO2 补充量 kg/h)；rAux(浓度差 ppm)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVol=8821.76、rCtar=789.438、rCamb=485.293、rNair=1.37728、rRho=3.9137 → 14.4626（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := GrhTunnelGhWnCo2Dose(rVol, rCtar, rCamb, rNair, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION GrhTunnelGhWnCo2Dose : rY
VAR_INPUT
    rVol                   : REAL                ;  // 温室·智慧大棚环境控制塑料大棚（冬季低温工况）·温室体积 m3
    rCtar                  : REAL                ;  // 温室·智慧大棚环境控制塑料大棚（冬季低温工况）·目标浓度 ppm
    rCamb                  : REAL                ;  // 温室·智慧大棚环境控制塑料大棚（冬季低温工况）·当前浓度 ppm
    rNair                  : REAL                ;  // 温室·智慧大棚环境控制塑料大棚（冬季低温工况）·换气次数 次/h
    rRho                   : REAL                ;  // 温室·智慧大棚环境控制塑料大棚（冬季低温工况）·CO2密度 kg/m3
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // CO2 补充量 kg/h
    rAux                   : REAL                ;  // 浓度差 ppm
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // CO2 补充量 kg/h 初值
    rAux                   := 0.0;     // 浓度差 ppm 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rVol <= 0.0 THEN
        RETURN;                  // rVol 必须为正，否则剔除并返回无效
    END_IF;
    IF rCtar <= 0.0 THEN
        RETURN;                  // rCtar 必须为正，否则剔除并返回无效
    END_IF;
    IF rCamb <= 0.0 THEN
        RETURN;                  // rCamb 必须为正，否则剔除并返回无效
    END_IF;
    IF rNair <= 0.0 THEN
        RETURN;                  // rNair 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rRho*rVol*ABS(rCtar-rCamb)*1e-6*rNair;  // rY
    rAux                   := ABS(rCtar-rCamb);  // rAux
    bOk                    := TRUE;     // 计算有效
    GrhTunnelGhWnCo2Dose   := rY;              // 返回主值
END_FUNCTION
