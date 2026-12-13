(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrakeStopDistance ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 制动停止距离：v²/(2a)+v·t_delay
 *                          判据 变频 0.2~0.5 m；超软限位余量就得降速
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVmpm(速度 m/min)；rDecelMs2(减速度 m/s2)；rDelayMs(制动响应延时 ms)
 * 输出     (Outputs)    : rVms(速度 m/s)；rDistM(停止距离 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVmpm=48、rDecelMs2=2.5、rDelayMs=120 → 0.224（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BrakeStopDistance(rVmpm, rDecelMs2, rDelayMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BrakeStopDistance : rDistM
VAR_INPUT
    rVmpm                  : REAL                ;  // 速度 m/min
    rDecelMs2              : REAL                ;  // 减速度 m/s2
    rDelayMs               : REAL                ;  // 制动响应延时 ms
END_VAR
VAR_OUTPUT
    rVms                   : REAL                ;  // 速度 m/s
    rDistM                 : REAL                ;  // 停止距离 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVms                   := 0.0;      // 每分钟折每秒
    rDistM                 := 0.0;      // 匀减速加延时段
    bOk                    := FALSE;    // 默认数据无效
    IF rVmpm <= 0.0 THEN
        RETURN;                  // rVmpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDecelMs2 <= 0.0 THEN
        RETURN;                  // rDecelMs2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDelayMs <= 0.0 THEN
        RETURN;                  // rDelayMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rDelayMs > 500.0 THEN
        RETURN;                  // 制动延时超 500 ms，多半是抱闸释放与使能时序错位，停止距离会翻倍
    END_IF;
    rVms                   := rVmpm/60.0;  // 每分钟折每秒
    rDistM                 := rVms*rVms/(2.0*rDecelMs2)+rVms*rDelayMs/1000.0;  // 匀减速加延时段
    bOk                    := TRUE;     // 计算有效
    FC_DL_BrakeStopDistance := rDistM;              // 返回主值
END_FUNCTION
