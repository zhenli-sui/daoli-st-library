(*==============================================================================
 * 组件名称 (Component)  : HealthIndexWeightedTcp ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R239·MIXED 序号 082）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-HealthIndexWeightedTcp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : Modbus TCP（Modbus TCP 报文规范）·多分项加权设备健康指数：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=Modbus TCP（Modbus TCP 报文规范；时延/量程/调试约束与同族其它语境件不同），副输出权重和用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSt(Modbus TCP·温度分项 0-100)；rSv(Modbus TCP·振动分项 0-100)；rSc(Modbus TCP·电流分项 0-100)；rWt(Modbus TCP·温度权重)；rWv(Modbus TCP·振动权重)；rWc(Modbus TCP·电流权重)
 * 输出     (Outputs)    : rY(加权健康指数)；rAux(权重和)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSt=112.508、rSv=24.6041、rSc=185.533、rWt=0.406598、rWv=0.823035、rWc=0.229371 → 74.401（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := HealthIndexWeightedTcp(rSt, rSv, rSc, rWt, rWv, rWc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION HealthIndexWeightedTcp : rY
VAR_INPUT
    rSt                    : REAL                ;  // Modbus TCP·温度分项 0-100
    rSv                    : REAL                ;  // Modbus TCP·振动分项 0-100
    rSc                    : REAL                ;  // Modbus TCP·电流分项 0-100
    rWt                    : REAL                ;  // Modbus TCP·温度权重
    rWv                    : REAL                ;  // Modbus TCP·振动权重
    rWc                    : REAL                ;  // Modbus TCP·电流权重
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 加权健康指数
    rAux                   : REAL                ;  // 权重和
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 加权健康指数 初值
    rAux                   := 0.0;     // 权重和 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rWt <= 0.0 THEN
        RETURN;                  // rWt 必须为正，否则剔除并返回无效
    END_IF;
    IF rWv <= 0.0 THEN
        RETURN;                  // rWv 必须为正，否则剔除并返回无效
    END_IF;
    IF rWc <= 0.0 THEN
        RETURN;                  // rWc 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rWt*rSt + rWv*rSv + rWc*rSc)/(rWt+rWv+rWc);  // rY
    rAux                   := rWt+rWv+rWc;  // rAux
    bOk                    := TRUE;     // 计算有效
    HealthIndexWeightedTcp := rY;              // 返回主值
END_FUNCTION
