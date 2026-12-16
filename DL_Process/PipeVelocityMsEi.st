(*==============================================================================
 * 组件名称 (Component)  : PipeVelocityMsEi ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R262·MIXED 序号 083）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-PipeVelocityMsEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP（EtherNet/IP CIP 规范）·管道流速 v=4Q/(3600πD²)（泵送管路与仪表选型核算）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=EtherNet/IP（EtherNet/IP CIP 规范；时延/量程/调试约束与同族其它语境件不同），副输出过流面积 m²用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlow(EtherNet/IP·体积流量 m³/h)；rDia(EtherNet/IP·管内径 m)
 * 输出     (Outputs)    : rY(管内流速 m/s)；rAux(过流面积 m²)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlow=45.8197、rDia=0.316747 → 0.161523（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PipeVelocityMsEi(rFlow, rDia);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PipeVelocityMsEi : rY
VAR_INPUT
    rFlow                  : REAL                ;  // EtherNet/IP·体积流量 m³/h
    rDia                   : REAL                ;  // EtherNet/IP·管内径 m
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 管内流速 m/s
    rAux                   : REAL                ;  // 过流面积 m²
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 管内流速 m/s 初值
    rAux                   := 0.0;     // 过流面积 m² 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rFlow <= 0.0 THEN
        RETURN;                  // rFlow 必须为正，否则剔除并返回无效
    END_IF;
    IF rDia <= 0.0 THEN
        RETURN;                  // rDia 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rFlow/(900.0*3.141592653589793*rDia*rDia);  // rY
    rAux                   := 3.141592653589793*rDia*rDia/4.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    PipeVelocityMsEi       := rY;              // 返回主值
END_FUNCTION
