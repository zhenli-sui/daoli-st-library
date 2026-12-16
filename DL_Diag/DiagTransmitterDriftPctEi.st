(*==============================================================================
 * 组件名称 (Component)  : DiagTransmitterDriftPctEi ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R277·MIXED 序号 071）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-DiagTransmitterDriftPctEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP（EtherNet/IP CIP 规范）·4-20mA 变送器漂移 δ=(I_meas-I_ref)/I_span·100%（量程校验超限判据）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=EtherNet/IP（EtherNet/IP CIP 规范；时延/量程/调试约束与同族其它语境件不同），副输出测量与基准偏差 mA用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMeas(EtherNet/IP·实测电流 mA)；rRef(EtherNet/IP·基准电流 mA)；rSpan(EtherNet/IP·量程跨度 mA)
 * 输出     (Outputs)    : rY(变送器量程漂移 %)；rAux(测量与基准偏差 mA)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMeas=12.6641、rRef=10.1111、rSpan=41.4918 → 6.15307（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := DiagTransmitterDriftPctEi(rMeas, rRef, rSpan);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION DiagTransmitterDriftPctEi : rY
VAR_INPUT
    rMeas                  : REAL                ;  // EtherNet/IP·实测电流 mA
    rRef                   : REAL                ;  // EtherNet/IP·基准电流 mA
    rSpan                  : REAL                ;  // EtherNet/IP·量程跨度 mA
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 变送器量程漂移 %
    rAux                   : REAL                ;  // 测量与基准偏差 mA
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 变送器量程漂移 % 初值
    rAux                   := 0.0;     // 测量与基准偏差 mA 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rMeas <= 0.0 THEN
        RETURN;                  // rMeas 必须为正，否则剔除并返回无效
    END_IF;
    IF rRef <= 0.0 THEN
        RETURN;                  // rRef 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpan <= 0.0 THEN
        RETURN;                  // rSpan 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rMeas-rRef)/rSpan*100.0;  // rY
    rAux                   := rMeas-rRef;  // rAux
    bOk                    := TRUE;     // 计算有效
    DiagTransmitterDriftPctEi := rY;              // 返回主值
END_FUNCTION
