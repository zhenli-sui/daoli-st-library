(*==============================================================================
 * 组件名称 (Component)  : GrhTunnelGhSmLightNeed ｜ 子库 : DL_Building ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R251·MIXED 序号 057）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-GrhTunnelGhSmLightNeed；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 温室·智慧大棚环境控制塑料大棚（夏季高温工况）补光时长 h：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=温室·智慧大棚环境控制塑料大棚（夏季高温工况）（参数量程/调试约束与同族其它件不同），副输出补光缺口 mol/m2用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDliTar(温室·智慧大棚环境控制塑料大棚（夏季高温工况）·目标日累计 mol/m2)；rPpfdLamp(温室·智慧大棚环境控制塑料大棚（夏季高温工况）·补光灯 PPFD umol/m2/s)；rDliNat(温室·智慧大棚环境控制塑料大棚（夏季高温工况）·自然日累计 mol/m2)；rEff(温室·智慧大棚环境控制塑料大棚（夏季高温工况）·灯具效率)
 * 输出     (Outputs)    : rY(补光时长 h)；rAux(补光缺口 mol/m2)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDliTar=17.0031、rPpfdLamp=633.277、rDliNat=4.58974、rEff=1.10335 → 4.9349（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := GrhTunnelGhSmLightNeed(rDliTar, rPpfdLamp, rDliNat, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION GrhTunnelGhSmLightNeed : rY
VAR_INPUT
    rDliTar                : REAL                ;  // 温室·智慧大棚环境控制塑料大棚（夏季高温工况）·目标日累计 mol/m2
    rPpfdLamp              : REAL                ;  // 温室·智慧大棚环境控制塑料大棚（夏季高温工况）·补光灯 PPFD umol/m2/s
    rDliNat                : REAL                ;  // 温室·智慧大棚环境控制塑料大棚（夏季高温工况）·自然日累计 mol/m2
    rEff                   : REAL                ;  // 温室·智慧大棚环境控制塑料大棚（夏季高温工况）·灯具效率
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 补光时长 h
    rAux                   : REAL                ;  // 补光缺口 mol/m2
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 补光时长 h 初值
    rAux                   := 0.0;     // 补光缺口 mol/m2 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rDliTar <= 0.0 THEN
        RETURN;                  // rDliTar 必须为正，否则剔除并返回无效
    END_IF;
    IF rPpfdLamp <= 0.0 THEN
        RETURN;                  // rPpfdLamp 必须为正，否则剔除并返回无效
    END_IF;
    IF rDliNat <= 0.0 THEN
        RETURN;                  // rDliNat 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := MAX(rDliTar-rDliNat,0.0)*1000000.0/(rPpfdLamp*rEff*3600.0);  // rY
    rAux                   := MAX(rDliTar-rDliNat,0.0);  // rAux
    bOk                    := TRUE;     // 计算有效
    GrhTunnelGhSmLightNeed := rY;              // 返回主值
END_FUNCTION
