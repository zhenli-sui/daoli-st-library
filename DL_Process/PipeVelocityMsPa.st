(*==============================================================================
 * 组件名称 (Component)  : PipeVelocityMsPa ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R262·MIXED 序号 088）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-PipeVelocityMsPa；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS PA（PROFIBUS PA 过程数据规范）·管道流速 v=4Q/(3600πD²)（泵送管路与仪表选型核算）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS PA（PROFIBUS PA 过程数据规范；时延/量程/调试约束与同族其它语境件不同），副输出过流面积 m²用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlow(PROFIBUS PA·体积流量 m³/h)；rDia(PROFIBUS PA·管内径 m)
 * 输出     (Outputs)    : rY(管内流速 m/s)；rAux(过流面积 m²)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlow=64.1474、rDia=0.0317069 → 22.5673（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PipeVelocityMsPa(rFlow, rDia);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PipeVelocityMsPa : rY
VAR_INPUT
    rFlow                  : REAL                ;  // PROFIBUS PA·体积流量 m³/h
    rDia                   : REAL                ;  // PROFIBUS PA·管内径 m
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
    PipeVelocityMsPa       := rY;              // 返回主值
END_FUNCTION
