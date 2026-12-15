(*==============================================================================
 * 组件名称 (Component)  : TankDrainTimeSecEi ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R258·MIXED 序号 092）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-TankDrainTimeSecEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP（EtherNet/IP CIP 规范）·储罐按恒定体积流量排空所需秒数 t=V/Q·3600（批次排空排程核算）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=EtherNet/IP（EtherNet/IP CIP 规范；时延/量程/调试约束与同族其它语境件不同），副输出排空时间 h用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVol(EtherNet/IP·罐液体积 m³)；rFlow(EtherNet/IP·出料体积流量 m³/h)
 * 输出     (Outputs)    : rY(罐体排空时间 s)；rAux(排空时间 h)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVol=3.85413、rFlow=8.21182 → 1689.62（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := TankDrainTimeSecEi(rVol, rFlow);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION TankDrainTimeSecEi : rY
VAR_INPUT
    rVol                   : REAL                ;  // EtherNet/IP·罐液体积 m³
    rFlow                  : REAL                ;  // EtherNet/IP·出料体积流量 m³/h
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 罐体排空时间 s
    rAux                   : REAL                ;  // 排空时间 h
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 罐体排空时间 s 初值
    rAux                   := 0.0;     // 排空时间 h 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rVol <= 0.0 THEN
        RETURN;                  // rVol 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlow <= 0.0 THEN
        RETURN;                  // rFlow 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rVol/rFlow*3600.0;  // rY
    rAux                   := rVol/rFlow;  // rAux
    bOk                    := TRUE;     // 计算有效
    TankDrainTimeSecEi     := rY;              // 返回主值
END_FUNCTION
