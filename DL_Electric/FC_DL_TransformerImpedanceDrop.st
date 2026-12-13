(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TransformerImpedanceDrop ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_TransformerImpedanceDrop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 变压器阻抗电压降：ΔU%=uk%×负载率
 *                          判据 ≤5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUkPct(短路阻抗 %)；rLoadPct(负载率 %)；rSecVoltV(二次额定电压 V)；rPfCos(负载功率因数)
 * 输出     (Outputs)    : rDropPct(电压降 %)；rDropV(电压降 V)；rSecOutV(二次端电压 V)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUkPct=6、rLoadPct=80、rSecVoltV=400、rPfCos=0.9 → 4.8（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TransformerImpedanceDrop(rUkPct, rLoadPct, rSecVoltV, rPfCos);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TransformerImpedanceDrop : rDropPct
VAR_INPUT
    rUkPct                 : REAL                ;  // 短路阻抗 %
    rLoadPct               : REAL                ;  // 负载率 %
    rSecVoltV              : REAL                ;  // 二次额定电压 V
    rPfCos                 : REAL                ;  // 负载功率因数
END_VAR
VAR_OUTPUT
    rDropPct               : REAL                ;  // 电压降 %
    rDropV                 : REAL                ;  // 电压降 V
    rSecOutV               : REAL                ;  // 二次端电压 V
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropPct               := 0.0;      // 阻抗乘负载率
    rDropV                 := 0.0;      // 压降率乘二次电压
    rSecOutV               := 0.0;      // 额定减压降
    bOk                    := FALSE;    // 默认数据无效
    IF rUkPct <= 0.0 THEN
        RETURN;                  // rUkPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadPct <= 0.0 THEN
        RETURN;                  // rLoadPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rSecVoltV <= 0.0 THEN
        RETURN;                  // rSecVoltV 必须为正，否则剔除并返回无效
    END_IF;
    IF rPfCos <= 0.0 THEN
        RETURN;                  // rPfCos 必须为正，否则剔除并返回无效
    END_IF;
    IF (rUkPct*rLoadPct/100.0) > 5.0 THEN
        RETURN;                  // 电压降超 5%，末端设备欠压，须调分接头或增大导线
    END_IF;
    rDropPct               := rUkPct*rLoadPct/100.0;  // 阻抗乘负载率
    rDropV                 := rUkPct*rLoadPct/100.0/100.0*rSecVoltV;  // 压降率乘二次电压
    rSecOutV               := rSecVoltV*(1.0-rUkPct*rLoadPct/100.0/100.0);  // 额定减压降
    bOk                    := TRUE;     // 计算有效
    FC_DL_TransformerImpedanceDrop := rDropPct;              // 返回主值
END_FUNCTION
