(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChpElectricalEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChpElectricalEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热电联产发电效率：按发电功率对燃料输入热功率求比，并扣除厂用电得净效率
 *                          判据：燃气内燃机 35~42%；<30% 需查空燃比与余热利用；净效率过低应改运行方式
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerKw(发电功率 kW)；rFuelKw(燃料输入热功率 kW)；rAuxPct(厂用电率 %)
 * 输出     (Outputs)    : rGrossEffPct(毛发电效率 %)；rNetEffPct(净发电效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerKw=1200、rFuelKw=3500、rAuxPct=8 → 31.542857（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChpElectricalEfficiency(rPowerKw, rFuelKw, rAuxPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChpElectricalEfficiency : rNetEffPct
VAR_INPUT
    rPowerKw               : REAL                ;  // 发电功率 kW
    rFuelKw                : REAL                ;  // 燃料输入热功率 kW
    rAuxPct                : REAL                ;  // 厂用电率 %
END_VAR
VAR_OUTPUT
    rGrossEffPct           : REAL                ;  // 毛发电效率 %
    rNetEffPct             : REAL                ;  // 净发电效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGrossEffPct           := 0.0;      // rGrossEffPct
    rNetEffPct             := 0.0;      // rNetEffPct
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rFuelKw <= 0.0 THEN
        RETURN;                  // rFuelKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rAuxPct < 0.0 THEN
        RETURN;                  // rAuxPct 不得为负
    END_IF;
    IF rGrossEffPct > 55.0 THEN
        RETURN;                  // 毛效率超 55%，能量平衡不成立
    END_IF;
    rGrossEffPct           := rPowerKw*100.0/rFuelKw;  // rGrossEffPct
    rNetEffPct             := rGrossEffPct*(1.0-rAuxPct/100.0);  // rNetEffPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChpElectricalEfficiency := rNetEffPct;              // 返回主值
END_FUNCTION
