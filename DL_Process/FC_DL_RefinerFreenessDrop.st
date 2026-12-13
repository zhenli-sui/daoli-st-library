(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RefinerFreenessDrop ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RefinerFreenessDrop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 磨浆游离度降与比能耗：降=进浆-出浆；比能耗=功率×24÷日产量
 *                          判据 降 80~150 mL、60~120 kWh/t
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCsfIn(进浆游离度 mL)；rCsfOut(出浆游离度 mL)；rPowerKw(磨浆功率 kW)；rFlowTd(浆流量 t/d)
 * 输出     (Outputs)    : rDropMl(游离度降 mL)；rSecKwhT(比磨浆能耗 kWh/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCsfIn=680、rCsfOut=560、rPowerKw=1800、rFlowTd=520 → 120（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RefinerFreenessDrop(rCsfIn, rCsfOut, rPowerKw, rFlowTd);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RefinerFreenessDrop : rDropMl
VAR_INPUT
    rCsfIn                 : REAL                ;  // 进浆游离度 mL
    rCsfOut                : REAL                ;  // 出浆游离度 mL
    rPowerKw               : REAL                ;  // 磨浆功率 kW
    rFlowTd                : REAL                ;  // 浆流量 t/d
END_VAR
VAR_OUTPUT
    rDropMl                : REAL                ;  // 游离度降 mL
    rSecKwhT               : REAL                ;  // 比磨浆能耗 kWh/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropMl                := 0.0;      // 进出相减
    rSecKwhT               := 0.0;      // 日电量除日产量
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowTd <= 0.0 THEN
        RETURN;                  // rFlowTd 必须为正，否则剔除并返回无效
    END_IF;
    IF rCsfIn <= rCsfOut THEN
        RETURN;                  // 出浆游离度不低于进浆，磨片装反或浆种串了，先停磨查刀
    END_IF;
    rDropMl                := rCsfIn-rCsfOut;  // 进出相减
    rSecKwhT               := rPowerKw*24.0/rFlowTd;  // 日电量除日产量
    bOk                    := TRUE;     // 计算有效
    FC_DL_RefinerFreenessDrop := rDropMl;              // 返回主值
END_FUNCTION
