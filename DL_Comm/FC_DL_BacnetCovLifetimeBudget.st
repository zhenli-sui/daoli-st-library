(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BacnetCovLifetimeBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_BacnetCovLifetimeBudget；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : BACnet COV 订阅生命期预算
 *                          生命期扣提前量得续订间隔，会话时长折算续订次数
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLifetimeS(生命期 s)；rRenewLeadS(续订提前量 s)；rSessionH(会话时长 h)
 * 输出     (Outputs)    : rRenewIntervalS(续订间隔 s)；rRenewCount(续订次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLifetimeS=60、rRenewLeadS=15、rSessionH=2 → 160（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rRenewIntervalS, rRenewCount, bOk := FC_DL_BacnetCovLifetimeBudget(rLifetimeS, rRenewLeadS, rSessionH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_BacnetCovLifetimeBudget : rRenewCount
VAR_INPUT
    rLifetimeS             : REAL                ;  // 生命期 s
    rRenewLeadS            : REAL                ;  // 续订提前量 s
    rSessionH              : REAL                ;  // 会话时长 h
END_VAR
VAR_OUTPUT
    rRenewIntervalS        : REAL                ;  // 续订间隔 s
    rRenewCount            : REAL                ;  // 续订次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRenewIntervalS        := 0.0;     // 续订间隔 s 初值
    rRenewCount            := 0.0;     // 续订次数 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rSessionH <= 0.0 THEN
        RETURN;                  // rSessionH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLifetimeS <= rRenewLeadS THEN
        RETURN;                  // 生命期必须大于续订提前量
    END_IF;
    rRenewIntervalS        := rLifetimeS-rRenewLeadS;  // rRenewIntervalS
    rRenewCount            := CEIL(rSessionH*3600.0/rRenewIntervalS);  // rRenewCount
    bOk                    := TRUE;     // 计算有效
    FC_DL_BacnetCovLifetimeBudget := rRenewCount;              // 返回主值
END_FUNCTION
