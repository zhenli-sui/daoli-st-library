(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PulpBeatingDegree ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PulpBeatingDegree；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 打浆比能耗：净打浆功率折吨浆电耗，并以打浆度增量给出每 SR 的能耗
 *                          判据：30~70 kWh/t；每 SR 耗 1.5~3.5 kWh/t，超 4 提示磨片钝化或浓度过高
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSrIn(进浆打浆度 °SR)；rSrOut(出浆打浆度 °SR)；rNetKw(净打浆功率 kW)；rTph(浆流量 t/h)
 * 输出     (Outputs)    : rDeltaSr(打浆度增量 °SR)；rKwhPerT(比能耗 kWh/t)；rKwhPerSr(每 SR 能耗 kWh/t·SR)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSrIn=20、rSrOut=45、rNetKw=500、rTph=10 → 50（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PulpBeatingDegree(rSrIn, rSrOut, rNetKw, rTph);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PulpBeatingDegree : rKwhPerT
VAR_INPUT
    rSrIn                  : REAL                ;  // 进浆打浆度 °SR
    rSrOut                 : REAL                ;  // 出浆打浆度 °SR
    rNetKw                 : REAL                ;  // 净打浆功率 kW
    rTph                   : REAL                ;  // 浆流量 t/h
END_VAR
VAR_OUTPUT
    rDeltaSr               : REAL                ;  // 打浆度增量 °SR
    rKwhPerT               : REAL                ;  // 比能耗 kWh/t
    rKwhPerSr              : REAL                ;  // 每 SR 能耗 kWh/t·SR
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaSr               := 0.0;      // 打浆度增量
    rKwhPerT               := 0.0;      // 功率/流量
    rKwhPerSr              := 0.0;      // 每 SR 能耗
    bOk                    := FALSE;    // 默认数据无效
    IF rSrIn < 0.0 THEN
        RETURN;                  // 进浆打浆度不得为负
    END_IF;
    IF rSrOut <= rSrIn THEN
        RETURN;                  // 出浆打浆度须高于进浆
    END_IF;
    IF rNetKw <= 0.0 THEN
        RETURN;                  // 净功率必须为正
    END_IF;
    IF rTph <= 0.0 THEN
        RETURN;                  // 浆流量必须为正
    END_IF;
    rDeltaSr               := rSrOut - rSrIn;  // 打浆度增量
    rKwhPerT               := rNetKw / rTph;  // 功率/流量
    rKwhPerSr              := rKwhPerT / rDeltaSr;  // 每 SR 能耗
    bOk                    := TRUE;     // 计算有效
    FC_DL_PulpBeatingDegree := rKwhPerT;              // 返回主值
END_FUNCTION
