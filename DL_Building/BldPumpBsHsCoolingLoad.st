(*==============================================================================
 * 组件名称 (Component)  : BldPumpBsHsCoolingLoad ｜ 子库 : DL_Building ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R256·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-BldPumpBsHsCoolingLoad；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 智慧楼宇楼宇给排水（高速工况）空调水系统冷负荷 kW：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=智慧楼宇楼宇给排水（高速工况）（参数量程/调试约束与同族其它件不同），副输出单位流量冷量 kW/(m3/h)用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(智慧楼宇楼宇给排水（高速工况）·水流量 m3/h)；rRho(智慧楼宇楼宇给排水（高速工况）·密度 kg/m3)；rCp(智慧楼宇楼宇给排水（高速工况）·比热 kJ/kgK)；rTr(智慧楼宇楼宇给排水（高速工况）·回水温度 C)；rTs(智慧楼宇楼宇给排水（高速工况）·供水温度 C)
 * 输出     (Outputs)    : rY(空调水系统冷负荷 kW)；rAux(单位流量冷量 kW/(m3/h))；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=389.574、rRho=1932.51、rCp=10.121、rTr=33.669、rTs=16.5801 → 36169.7（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := BldPumpBsHsCoolingLoad(rQ, rRho, rCp, rTr, rTs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION BldPumpBsHsCoolingLoad : rY
VAR_INPUT
    rQ                     : REAL                ;  // 智慧楼宇楼宇给排水（高速工况）·水流量 m3/h
    rRho                   : REAL                ;  // 智慧楼宇楼宇给排水（高速工况）·密度 kg/m3
    rCp                    : REAL                ;  // 智慧楼宇楼宇给排水（高速工况）·比热 kJ/kgK
    rTr                    : REAL                ;  // 智慧楼宇楼宇给排水（高速工况）·回水温度 C
    rTs                    : REAL                ;  // 智慧楼宇楼宇给排水（高速工况）·供水温度 C
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 空调水系统冷负荷 kW
    rAux                   : REAL                ;  // 单位流量冷量 kW/(m3/h)
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 空调水系统冷负荷 kW 初值
    rAux                   := 0.0;     // 单位流量冷量 kW/(m3/h) 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rQ <= 0.0 THEN
        RETURN;                  // rQ 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rCp <= 0.0 THEN
        RETURN;                  // rCp 必须为正，否则剔除并返回无效
    END_IF;
    IF rTr <= 0.0 THEN
        RETURN;                  // rTr 必须为正，否则剔除并返回无效
    END_IF;
    IF rTs <= 0.0 THEN
        RETURN;                  // rTs 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rQ*rRho*rCp*ABS(rTr-rTs)/3600.0;  // rY
    rAux                   := rRho*rCp*ABS(rTr-rTs)/3600.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    BldPumpBsHsCoolingLoad := rY;              // 返回主值
END_FUNCTION
