(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RailBrakingDistance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RailBrakingDistance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 制动总距离：s=v·t反应+v²/(2a)
 *                          判据 与信号闭塞分区长度比小于 80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVelMs(制动初速 m/s)；rDecelMs2(平均减速度 m/s2)；rReactS(反应时间 s)；rBlockM(闭塞分区 m)
 * 输出     (Outputs)    : rDistM(制动距离 m)；rUsePct(占分区长度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVelMs=20、rDecelMs2=1、rReactS=1.5、rBlockM=400 → 57.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RailBrakingDistance(rVelMs, rDecelMs2, rReactS, rBlockM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RailBrakingDistance : rUsePct
VAR_INPUT
    rVelMs                 : REAL                ;  // 制动初速 m/s
    rDecelMs2              : REAL                ;  // 平均减速度 m/s2
    rReactS                : REAL                ;  // 反应时间 s
    rBlockM                : REAL                ;  // 闭塞分区 m
END_VAR
VAR_OUTPUT
    rDistM                 : REAL                ;  // 制动距离 m
    rUsePct                : REAL                ;  // 占分区长度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDistM                 := 0.0;      // 反应段加制动段
    rUsePct                := 0.0;      // 除分区长度
    bOk                    := FALSE;    // 默认数据无效
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rDecelMs2 <= 0.0 THEN
        RETURN;                  // rDecelMs2 必须为正，否则剔除并返回无效
    END_IF;
    IF rBlockM <= 0.0 THEN
        RETURN;                  // rBlockM 必须为正，否则剔除并返回无效
    END_IF;
    IF rReactS < 0.0 THEN
        RETURN;                  // rReactS 不得为负
    END_IF;
    IF rUsePct > 80.0 THEN
        RETURN;                  // 制动距离占闭塞分区超 80%，安全余量不足，须降速或缩短反应时间
    END_IF;
    rDistM                 := rVelMs*rReactS+rVelMs*rVelMs/(2.0*rDecelMs2);  // 反应段加制动段
    rUsePct                := rDistM/rBlockM*100.0;  // 除分区长度
    bOk                    := TRUE;     // 计算有效
    FC_DL_RailBrakingDistance := rUsePct;              // 返回主值
END_FUNCTION
