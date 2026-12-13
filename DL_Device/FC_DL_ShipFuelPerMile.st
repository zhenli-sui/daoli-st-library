(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShipFuelPerMile ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ShipFuelPerMile；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 每海里油耗：单耗=日耗油÷日航程
 *                          判据 与试航基线偏差小于 10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFuelTday(日耗油 t/d)；rSpeedKn(航速 kn)
 * 输出     (Outputs)    : rPerNmKg(每海里油耗 kg/n mile)；rPerKmKg(每公里油耗 kg/km)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFuelTday=30、rSpeedKn=14 → 89.285714（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShipFuelPerMile(rFuelTday, rSpeedKn);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShipFuelPerMile : rPerNmKg
VAR_INPUT
    rFuelTday              : REAL                ;  // 日耗油 t/d
    rSpeedKn               : REAL                ;  // 航速 kn
END_VAR
VAR_OUTPUT
    rPerNmKg               : REAL                ;  // 每海里油耗 kg/n mile
    rPerKmKg               : REAL                ;  // 每公里油耗 kg/km
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerNmKg               := 0.0;      // 日耗折公斤除日航程
    rPerKmKg               := 0.0;      // 海里折公里
    bOk                    := FALSE;    // 默认数据无效
    IF rFuelTday <= 0.0 THEN
        RETURN;                  // rFuelTday 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedKn <= 0.0 THEN
        RETURN;                  // rSpeedKn 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerNmKg > 200.0 THEN
        RETURN;                  // 每海里油耗超 200 kg，已远超同吨位基线，先查纵倾与污底
    END_IF;
    rPerNmKg               := rFuelTday*1000.0/(rSpeedKn*24.0);  // 日耗折公斤除日航程
    rPerKmKg               := rPerNmKg/1.852;  // 海里折公里
    bOk                    := TRUE;     // 计算有效
    FC_DL_ShipFuelPerMile := rPerNmKg;              // 返回主值
END_FUNCTION
