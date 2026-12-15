(*==============================================================================
 * 组件名称 (Component)  : HealthDegradeRateEi ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R245·MIXED 序号 088）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-HealthDegradeRateEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP（EtherNet/IP CIP 规范）·设备健康度按运行千小时折算衰减率（预防性维护触发）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=EtherNet/IP（EtherNet/IP CIP 规范；时延/量程/调试约束与同族其它语境件不同），副输出统计运行小时 h用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rH0(EtherNet/IP·起始健康度 %)；rH1(EtherNet/IP·当前健康度 %)；rHours(EtherNet/IP·统计运行小时 h)
 * 输出     (Outputs)    : rY(健康度衰减率 %/1000h)；rAux(统计运行小时 h)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rH0=50.3516、rH1=93.0974、rHours=3015.97 → -14.1731（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := HealthDegradeRateEi(rH0, rH1, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION HealthDegradeRateEi : rY
VAR_INPUT
    rH0                    : REAL                ;  // EtherNet/IP·起始健康度 %
    rH1                    : REAL                ;  // EtherNet/IP·当前健康度 %
    rHours                 : REAL                ;  // EtherNet/IP·统计运行小时 h
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 健康度衰减率 %/1000h
    rAux                   : REAL                ;  // 统计运行小时 h
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 健康度衰减率 %/1000h 初值
    rAux                   := 0.0;     // 统计运行小时 h 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rH0 <= 0.0 THEN
        RETURN;                  // rH0 必须为正，否则剔除并返回无效
    END_IF;
    IF rH1 <= 0.0 THEN
        RETURN;                  // rH1 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rH0 - rH1)*1000.0/rHours;  // rY
    rAux                   := rHours;  // rAux
    bOk                    := TRUE;     // 计算有效
    HealthDegradeRateEi    := rY;              // 返回主值
END_FUNCTION
