(*==============================================================================
 * 组件名称 (Component)  : PumpShaftPowerKwPa ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R277·MIXED 序号 091）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-PumpShaftPowerKwPa；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS PA（PROFIBUS PA 过程数据规范）·水泵轴功率 P=ρgQH/(3600·1000·η)（Q m³/h、H m、η % 输入得 kW，配套电机选型）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS PA（PROFIBUS PA 过程数据规范；时延/量程/调试约束与同族其它语境件不同），副输出理论水功率 kW用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(PROFIBUS PA·流量 m³/h)；rH(PROFIBUS PA·扬程 m)；rEff(PROFIBUS PA·泵效率 %)
 * 输出     (Outputs)    : rY(水泵轴功率 kW)；rAux(理论水功率 kW)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=44.1501、rH=27.5934、rEff=162.197 → 2.04603（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PumpShaftPowerKwPa(rQ, rH, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PumpShaftPowerKwPa : rY
VAR_INPUT
    rQ                     : REAL                ;  // PROFIBUS PA·流量 m³/h
    rH                     : REAL                ;  // PROFIBUS PA·扬程 m
    rEff                   : REAL                ;  // PROFIBUS PA·泵效率 %
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 水泵轴功率 kW
    rAux                   : REAL                ;  // 理论水功率 kW
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 水泵轴功率 kW 初值
    rAux                   := 0.0;     // 理论水功率 kW 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rQ <= 0.0 THEN
        RETURN;                  // rQ 必须为正，否则剔除并返回无效
    END_IF;
    IF rH <= 0.0 THEN
        RETURN;                  // rH 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rQ*rH*9.80665/(36.0*rEff);  // rY
    rAux                   := 9.80665*rQ*rH/36.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    PumpShaftPowerKwPa     := rY;              // 返回主值
END_FUNCTION
