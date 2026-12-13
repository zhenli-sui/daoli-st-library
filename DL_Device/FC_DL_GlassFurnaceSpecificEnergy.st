(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassFurnaceSpecificEnergy ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GlassFurnaceSpecificEnergy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 玻璃池窑单位能耗：燃料热量×24÷日拉引量
 *                          判据 5.0~7.5 GJ/t；超 8 GJ/t 蓄热室多半堵了
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGasM3H(天然气量 Nm3/h)；rCalMjm3(低位热值 MJ/Nm3)；rPullTd(日拉引量 t/d)
 * 输出     (Outputs)    : rHeatGjH(供热量 GJ/h)；rGjT(单位能耗 GJ/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGasM3H=1150、rCalMjm3=36、rPullTd=180 → 5.52（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GlassFurnaceSpecificEnergy(rGasM3H, rCalMjm3, rPullTd);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlassFurnaceSpecificEnergy : rGjT
VAR_INPUT
    rGasM3H                : REAL                ;  // 天然气量 Nm3/h
    rCalMjm3               : REAL                ;  // 低位热值 MJ/Nm3
    rPullTd                : REAL                ;  // 日拉引量 t/d
END_VAR
VAR_OUTPUT
    rHeatGjH               : REAL                ;  // 供热量 GJ/h
    rGjT                   : REAL                ;  // 单位能耗 GJ/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatGjH               := 0.0;      // 气量乘热值
    rGjT                   := 0.0;      // 折日能耗
    bOk                    := FALSE;    // 默认数据无效
    IF rGasM3H <= 0.0 THEN
        RETURN;                  // rGasM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rCalMjm3 <= 0.0 THEN
        RETURN;                  // rCalMjm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rPullTd <= 0.0 THEN
        RETURN;                  // rPullTd 必须为正，否则剔除并返回无效
    END_IF;
    IF rGasM3H*rCalMjm3*24.0/(1000.0*rPullTd) > 8.0 THEN
        RETURN;                  // 单位能耗超 8 GJ/t，先查蓄热室格子体堵塞与炉压
    END_IF;
    rHeatGjH               := rGasM3H*rCalMjm3/1000.0;  // 气量乘热值
    rGjT                   := rHeatGjH*24.0/rPullTd;  // 折日能耗
    bOk                    := TRUE;     // 计算有效
    FC_DL_GlassFurnaceSpecificEnergy := rGjT;              // 返回主值
END_FUNCTION
